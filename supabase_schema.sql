-- 9Class ALS Supabase Schema

-- Enable UUID extension
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Roles Enum (Check if exists first)
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_role') THEN
        CREATE TYPE user_role AS ENUM ('system_admin', 'center_admin', 'teacher', 'student');
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'center_status') THEN
        CREATE TYPE center_status AS ENUM ('pending', 'approved', 'rejected');
    END IF;
END $$;

-- 2. ALS Centers Table
CREATE TABLE IF NOT EXISTS als_centers (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    location TEXT NOT NULL,
    status center_status DEFAULT 'pending',
    admin_id UUID, -- Set after admin profile creation
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Profiles Table (Extends Supabase Auth)
CREATE TABLE IF NOT EXISTS profiles (
    id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
    email TEXT UNIQUE NOT NULL,
    full_name TEXT NOT NULL,
    role user_role NOT NULL,
    als_center_id UUID REFERENCES als_centers(id),
    is_verified BOOLEAN DEFAULT FALSE,
    is_active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Core Subjects (Created by Center Admin)
CREATE TABLE IF NOT EXISTS core_subjects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    als_center_id UUID REFERENCES als_centers(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Subjects (Created by Teacher)
CREATE TABLE IF NOT EXISTS subjects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    teacher_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    core_subject_id UUID REFERENCES core_subjects(id) ON DELETE CASCADE,
    code TEXT UNIQUE NOT NULL,
    description TEXT,
    password TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Enrollments
CREATE TABLE IF NOT EXISTS enrollments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    enrolled_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(student_id, subject_id)
);

-- 7. Learning Materials
CREATE TABLE IF NOT EXISTS learning_materials (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    file_type TEXT NOT NULL, -- e.g., 'pdf', 'mp4', 'png'
    file_url TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 8. Lessons
CREATE TABLE IF NOT EXISTS lessons (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    content TEXT, -- Markdown or JSON
    order_index INT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 9. Announcements
CREATE TABLE IF NOT EXISTS announcements (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    teacher_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    content TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 10. Student Progress
CREATE TABLE IF NOT EXISTS student_progress (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    lesson_id UUID REFERENCES lessons(id) ON DELETE CASCADE,
    status TEXT DEFAULT 'completed',
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(student_id, lesson_id)
);

-- 11. System Settings
CREATE TABLE IF NOT EXISTS system_settings (
    id INT PRIMARY KEY DEFAULT 1,
    is_maintenance_mode BOOLEAN DEFAULT FALSE,
    global_announcement TEXT,
    updated_at TIMESTAMPTZ DEFAULT NOW(),
    CONSTRAINT single_row CHECK (id = 1)
);

-- Insert default settings if not present
INSERT INTO system_settings (id, is_maintenance_mode, global_announcement) 
VALUES (1, FALSE, NULL)
ON CONFLICT (id) DO NOTHING;

-- RLS POLICIES
ALTER TABLE als_centers ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE system_settings ENABLE ROW LEVEL SECURITY;

-- 1. als_centers Policies
DROP POLICY IF EXISTS "Allow anonymous center registration" ON als_centers;
CREATE POLICY "Allow anonymous center registration" 
ON als_centers FOR INSERT TO public 
WITH CHECK (status = 'pending');

DROP POLICY IF EXISTS "Allow public center viewing" ON als_centers;
CREATE POLICY "Allow public center viewing" 
ON als_centers FOR SELECT TO public 
USING (true);

DROP POLICY IF EXISTS "System Admin Full Access" ON als_centers;
CREATE POLICY "System Admin Full Access" 
ON als_centers FOR ALL TO authenticated 
USING (
    (auth.jwt() -> 'user_metadata' ->> 'role') = 'system_admin'
);

-- 2. profiles Policies
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON profiles;
CREATE POLICY "Public profiles are viewable by everyone" 
ON profiles FOR SELECT USING (true);

DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
CREATE POLICY "Users can update own profile" 
ON profiles FOR UPDATE USING (auth.uid() = id);

DROP POLICY IF EXISTS "System Admin Profile Management" ON profiles;
CREATE POLICY "System Admin Profile Management"
ON profiles FOR ALL TO authenticated
USING (
    (auth.jwt() -> 'user_metadata' ->> 'role') = 'system_admin'
);

-- 3. system_settings Policies
DROP POLICY IF EXISTS "Allow everyone to view settings" ON system_settings;
CREATE POLICY "Allow everyone to view settings"
ON system_settings FOR SELECT TO public
USING (true);

DROP POLICY IF EXISTS "Allow system admins to manage settings" ON system_settings;
CREATE POLICY "Allow system admins to manage settings"
ON system_settings FOR ALL TO public
USING (
    (auth.jwt() -> 'user_metadata' ->> 'role') = 'system_admin'
);

-- TRIGGERS & FUNCTIONS

-- Trigger to create a profile when a new user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
    INSERT INTO public.profiles (id, email, full_name, role)
    VALUES (
        NEW.id,
        NEW.email,
        COALESCE(NEW.raw_user_meta_data->>'full_name', ''),
        (COALESCE(NEW.raw_user_meta_data->>'role', 'student'))::user_role
    );
    RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
    AFTER INSERT ON auth.users
    FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- Trigger for updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

DROP TRIGGER IF EXISTS update_profiles_updated_at ON profiles;
CREATE TRIGGER update_profiles_updated_at BEFORE UPDATE ON profiles FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

DROP TRIGGER IF EXISTS update_als_centers_updated_at ON als_centers;
CREATE TRIGGER update_als_centers_updated_at BEFORE UPDATE ON als_centers FOR EACH ROW EXECUTE PROCEDURE update_updated_at_column();

-- Enable Realtime
DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND tablename = 'als_centers') THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE als_centers;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND tablename = 'profiles') THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE profiles;
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_publication_tables WHERE pubname = 'supabase_realtime' AND tablename = 'system_settings') THEN
        ALTER PUBLICATION supabase_realtime ADD TABLE system_settings;
    END IF;
END $$;

 - -   4 .   c o r e _ s u b j e c t s   P o l i c i e s 
 A L T E R   T A B L E   c o r e _ s u b j e c t s   E N A B L E   R O W   L E V E L   S E C U R I T Y ; 
 
 D R O P   P O L I C Y   I F   E X I S T S   \  
 C e n t e r  
 A d m i n  
 F u l l  
 A c c e s s \   O N   c o r e _ s u b j e c t s ; 
 C R E A T E   P O L I C Y   \ C e n t e r  
 A d m i n  
 F u l l  
 A c c e s s \   
 O N   c o r e _ s u b j e c t s   F O R   A L L   T O   a u t h e n t i c a t e d   
 U S I N G   ( 
         ( a u t h . j w t ( )   - >   ' u s e r _ m e t a d a t a '   - > >   ' r o l e ' )   =   ' c e n t e r _ a d m i n '   A N D   
         a l s _ c e n t e r _ i d   =   ( a u t h . j w t ( )   - >   ' u s e r _ m e t a d a t a '   - > >   ' a l s _ c e n t e r _ i d ' ) : : u u i d 
 ) 
 W I T H   C H E C K   ( 
         ( a u t h . j w t ( )   - >   ' u s e r _ m e t a d a t a '   - > >   ' r o l e ' )   =   ' c e n t e r _ a d m i n '   A N D   
         a l s _ c e n t e r _ i d   =   ( a u t h . j w t ( )   - >   ' u s e r _ m e t a d a t a '   - > >   ' a l s _ c e n t e r _ i d ' ) : : u u i d 
 ) ; 
 
 D R O P   P O L I C Y   I F   E X I S T S   \ P u b l i c  
 V i e w  
 S u b j e c t s \   O N   c o r e _ s u b j e c t s ; 
 C R E A T E   P O L I C Y   \ P u b l i c  
 V i e w  
 S u b j e c t s \   
 O N   c o r e _ s u b j e c t s   F O R   S E L E C T   T O   p u b l i c   
 U S I N G   ( t r u e ) ; 
  
 