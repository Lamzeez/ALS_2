import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/service_locator.dart';
import 'ui/screens/auth/center_admin_login_screen.dart';
import 'ui/screens/admin/center_admin_dashboard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(fileName: ".env");
  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );
  setupLocator();
  runApp(const CenterWebPortal());
}

class CenterWebApp extends StatelessWidget {
  const CenterWebApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '9Class ALS - Center Admin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue), useMaterial3: true),
      home: const CenterAuthWrapper(),
    );
  }
}

class CenterAuthWrapper extends StatelessWidget {
  const CenterAuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = snapshot.data?.session;
        if (session == null) return const CenterAdminLoginScreen();
        
        final user = session.user;
        final role = user.userMetadata?['role'];
        
        if (role == 'center_admin') {
          return FutureBuilder<Map<String, dynamic>>(
            future: Supabase.instance.client.from('profiles').select('is_verified').eq('id', user.id).single(),
            builder: (context, profileSnapshot) {
              if (profileSnapshot.connectionState == ConnectionState.waiting) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              
              final isVerified = profileSnapshot.data?['is_verified'] ?? false;
              if (!isVerified) {
                return Scaffold(
                  body: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.hourglass_empty, size: 64, color: Colors.orange),
                        const SizedBox(height: 16),
                        const Text("Account Pending Approval", 
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        const Padding(
                          padding: EdgeInsets.all(32.0),
                          child: Text("Your ALS Center application is currently being reviewed or has been rejected. Please contact the System Admin for more information.", 
                            textAlign: TextAlign.center),
                        ),
                        ElevatedButton(
                          onPressed: () => Supabase.instance.client.auth.signOut(),
                          child: const Text("Logout and try again"),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return const CenterAdminDashboard();
            },
          );
        } else {
          return const Scaffold(body: Center(child: Text("Access Denied: You must be a Center Admin")));
        }
      },
    );
  }
}

// Wrapper for main call
class CenterWebPortal extends StatelessWidget {
  const CenterWebPortal({super.key});
  @override
  Widget build(BuildContext context) => const CenterWebApp();
}
