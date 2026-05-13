import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'core/service_locator.dart';
import 'ui/screens/auth/login_screen.dart';
import 'ui/screens/admin/admin_dashboard.dart';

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
        if (session == null) return const LoginScreen();
        
        final role = session.user.userMetadata?['role'];
        if (role == 'center_admin') {
          return const AdminDashboard(role: 'center_admin');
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
