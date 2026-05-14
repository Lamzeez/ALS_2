import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/service_locator.dart';
import 'ui/screens/auth/login_screen.dart';
import 'ui/screens/student/student_dashboard.dart';
import 'ui/screens/teacher/teacher_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  setupLocator();
  runApp(const MobileApp());
}

class MobileApp extends StatelessWidget {
  const MobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '9Class ALS - Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue), useMaterial3: true),
      home: const MobileAuthWrapper(),
    );
  }
}

class MobileAuthWrapper extends StatelessWidget {
  const MobileAuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session;
        if (session == null) return const LoginScreen();
        
        final user = session.user;
        final role = user.userMetadata?['role'];
        
        if (role == 'teacher' || role == 'student') {
          return FutureBuilder<Map<String, dynamic>?>(
            future: Supabase.instance.client.from('profiles').select('is_verified').eq('id', user.id).maybeSingle(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }

              final isVerified = profileSnapshot.data?['is_verified'] ?? false;
              
              if (!isVerified) {
                return Scaffold(
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.hourglass_empty, size: 80, color: Colors.orange),
                          const SizedBox(height: 24),
                          const Text(
                            "Account Pending Approval",
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          const Text(
                            "Your registration has been received and is waiting for approval from your ALS Center Admin. Please check back later.",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                          const SizedBox(height: 48),
                          ElevatedButton(
                            onPressed: () => Supabase.instance.client.auth.signOut(),
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size.fromHeight(56),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            ),
                            child: const Text("Logout"),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return role == 'teacher' ? const TeacherDashboard() : const StudentDashboard();
            },
          );
        } else {
          return const Scaffold(body: Center(child: Text("Access Denied: Please use the Web Admin Portal")));
        }
      },
    );
  }
}
