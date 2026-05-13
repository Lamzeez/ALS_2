import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/service_locator.dart';
import 'ui/screens/auth/system_admin_login_screen.dart';
import 'ui/screens/admin/system_admin_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  setupLocator();
  runApp(const SystemWebPortal());
}

class SystemWebApp extends StatelessWidget {
  const SystemWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '9Class ALS - System Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple), useMaterial3: true),
      home: const SystemAuthWrapper(),
    );
  }
}

class SystemAuthWrapper extends StatelessWidget {
  const SystemAuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session;
        if (session == null) return const SystemAdminLoginScreen();
        
        final role = session.user.userMetadata?['role'];
        if (role == 'system_admin') {
          return const SystemAdminDashboard();
        } else {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.lock_person, size: 64, color: Colors.red),
                  const SizedBox(height: 16),
                  const Text("Access Denied: You must be the System Admin", 
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () => Supabase.instance.client.auth.signOut(),
                    child: const Text("Logout and try again"),
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }
}

class SystemWebPortal extends StatelessWidget {
  const SystemWebPortal({super.key});
  @override
  Widget build(BuildContext context) => const SystemWebApp();
}
