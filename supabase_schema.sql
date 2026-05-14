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
    admin_id UUID,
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

-- 4. Core Subjects
CREATE TABLE IF NOT EXISTS core_subjects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name TEXT NOT NULL,
    als_center_id UUID REFERENCES als_centers(id) ON DELETE CASCADE,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. Subjects (Teacher Classroom Instances)
CREATE TABLE IF NOT EXISTS subjects (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    teacher_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    core_subject_id UUID REFERENCES core_subjects(id) ON DELETE CASCADE,
    als_center_id UUID REFERENCES als_centers(id) ON DELETE CASCADE,
    code TEXT UNIQUE NOT NULL,
    description TEXT,
    password TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Lessons
CREATE TABLE IF NOT EXISTS lessons (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    content TEXT,
    order_index INT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. Enrollments
CREATE TABLE IF NOT EXISTS enrollments (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    student_id UUID REFERENCES profiles(id) ON DELETE CASCADE,
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    enrolled_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(student_id, subject_id)
);

-- 8. Learning Materials
CREATE TABLE IF NOT EXISTS learning_materials (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    subject_id UUID REFERENCES subjects(id) ON DELETE CASCADE,
    title TEXT NOT NULL,
    file_type TEXT NOT NULL,
    file_url TEXT NOT NULL,
    created_at TIMESTAMPTZ DEFAULT NOW()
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

-- Default Settings
INSERT INTO system_settings (id, is_maintenance_mode) VALUES (1, FALSE) ON CONFLICT (id) DO NOTHING;

-- RLS Enablement
ALTER TABLE als_centers ENABLE ROW LEVEL SECURITY;
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE system_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE core_subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE subjects ENABLE ROW LEVEL SECURITY;
ALTER TABLE lessons ENABLE ROW LEVEL SECURITY;
ALTER TABLE learning_materials ENABLE ROW LEVEL SECURITY;
ALTER TABLE announcements ENABLE ROW LEVEL SECURITY;
ALTER TABLE enrollments ENABLE ROW LEVEL SECURITY;

-- POLICIES

-- profiles
DROP POLICY IF EXISTS "Public profiles are viewable by everyone" ON profiles;
CREATE POLICY "Public profiles are viewable by everyone" ON profiles FOR SELECT USING (true);
DROP POLICY IF EXISTS "Users can update own profile" ON profiles;
CREATE POLICY "Users can update own profile" ON profiles FOR UPDATE USING (auth.uid() = id);
DROP POLICY IF EXISTS "System Admin Profile Management" ON profiles;
CREATE POLICY "System Admin Profile Management" ON profiles FOR ALL TO authenticated USING ((auth.jwt() -> 'user_metadata' ->> 'role') = 'system_admin');
DROP POLICY IF EXISTS "Center Admin Profile Management" ON profiles;
CREATE POLICY "Center Admin Profile Management" ON profiles FOR UPDATE TO authenticated USING (
    (auth.jwt() -> 'user_metadata' ->> 'role') = 'center_admin' AND 
    als_center_id = (SELECT als_center_id FROM profiles WHERE id = auth.uid())
);

-- als_centers
DROP POLICY IF EXISTS "Allow anonymous center registration" ON als_centers;
CREATE POLICY "Allow anonymous center registration" ON als_centers FOR INSERT TO public WITH CHECK (status = 'pending');
DROP POLICY IF EXISTS "Allow public center viewing" ON als_centers;
CREATE POLICY "Allow public center viewing" ON als_centers FOR SELECT TO public USING (true);
DROP POLICY IF EXISTS "System Admin Full Access" ON als_centers;
CREATE POLICY "System Admin Full Access" ON als_centers FOR ALL TO authenticated USING ((auth.jwt() -> 'user_metadata' ->> 'role') = 'system_admin');

-- core_subjects
DROP POLICY IF EXISTS "View subjects" ON core_subjects;
CREATE POLICY "View subjects" ON core_subjects FOR SELECT USING (true);
DROP POLICY IF EXISTS "Center Admin Manage Own Subjects" ON core_subjects;
CREATE POLICY "Center Admin Manage Own Subjects" ON core_subjects FOR ALL TO authenticated USING ((auth.jwt() -> 'user_metadata' ->> 'role') = 'center_admin');

-- subjects
DROP POLICY IF EXISTS "Teachers manage own subjects" ON subjects;
CREATE POLICY "Teachers manage own subjects" ON subjects FOR ALL TO authenticated USING (teacher_id = auth.uid() OR (auth.jwt() -> 'user_metadata' ->> 'role') = 'center_admin');
DROP POLICY IF EXISTS "Anyone view subjects" ON subjects;
CREATE POLICY "Anyone view subjects" ON subjects FOR SELECT TO authenticated USING (true);

-- Trigger Function
CREATE OR REPLACE FUNCTION public.handle_new_user() RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, role, als_center_id, is_verified, is_active)
  VALUES (
    NEW.id,
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'full_name', 'User'),
    (COALESCE(NEW.raw_user_meta_data->>'role', 'student'))::user_role,
    (NULLIF(NEW.raw_user_meta_data->>'als_center_id', ''))::uuid,
    FALSE,
    TRUE
  )
  ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    full_name = EXCLUDED.full_name,
    role = EXCLUDED.role,
    als_center_id = EXCLUDED.als_center_id;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created AFTER INSERT ON auth.users FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

-- Realtime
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
