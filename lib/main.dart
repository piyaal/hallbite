import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'about_page.dart';
import 'admin_home.dart';
import 'services.dart';
import 'student_home.dart';

// HallBite — Hall Food Token Management System (Flutter)
// Same HallBite Firebase backend as the website. Firebase is initialised
// from the native config files (android/app/google-services.json), which
// you download from the Firebase Console — see RUN-IN-VSCODE.md.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const HallBiteApp());
}

class HallBiteApp extends StatelessWidget {
  const HallBiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HallBite — Hall Food Token',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      home: const AuthGate(),
    );
  }
}

/// Session routing, mirroring the website:
/// signed out → landing page; signed in → the user's own panel by role.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
              body: Center(child: CircularProgressIndicator()));
        }
        final user = snap.data;
        if (user == null) return const LandingPage();
        return FutureBuilder<AppUser?>(
          future: Db.fetchProfile(user.uid),
          builder: (context, prof) {
            if (prof.connectionState == ConnectionState.waiting) {
              return const Scaffold(
                  body: Center(child: CircularProgressIndicator()));
            }
            final p = prof.data;
            if (p == null) {
              // Auth account without a profile doc — sign out to landing.
              FirebaseAuth.instance.signOut();
              return const LandingPage();
            }
            return p.isAdmin ? AdminHome(user: p) : StudentHome(user: p);
          },
        );
      },
    );
  }
}

class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('🍽️ HallBite')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 12),
          Text('Hall Food Token\nManagement System',
              style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          const Text(
              'Smart, Simple & Digital Meal Management. Buy lunch & dinner tokens, get a QR code, and verify once at the canteen — no token can ever be used twice.'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        const AuthPage(mode: 'login', role: 'student'))),
            child: const Text('Student Login'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        const AuthPage(mode: 'register', role: 'student'))),
            child: const Text('Student Register'),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) =>
                        const AuthPage(mode: 'login', role: 'admin'))),
            child: const Text('Admin Login'),
          ),
          const SizedBox(height: 24),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('🏫 5 Halls: BSMRH · JAMH · SJRH · AKBH · SJJIH\n'
                  '🍱 Lunch ৳50 · Dinner ৳60 (default, admin can change)\n'
                  '🎫 One-time tokens with unique ID + QR code\n'
                  '💳 Manual payment (admin approves) or online — online is SIMULATED until a real SSLCOMMERZ gateway is connected.'),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
              'Token verification happens at the canteen desk and requires an Admin login — students see their token status in My Tokens.',
              style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const AboutPage())),
            icon: const Icon(Icons.people),
            label: const Text('About Us'),
          ),
        ],
      ),
    );
  }
}

class AuthPage extends StatefulWidget {
  final String mode; // "login" | "register"
  final String role; // "student" | "admin" (register is always student)
  const AuthPage({super.key, required this.mode, required this.role});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final _name = TextEditingController();
  final _studentId = TextEditingController();
  final _email = TextEditingController();
  final _pass = TextEditingController();
  String _hall = kHalls.first;
  bool _busy = false;
  String _msg = '';

  bool get _isRegister => widget.mode == 'register';

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _msg = '';
    });
    try {
      if (_isRegister) {
        if (_name.text.trim().isEmpty || _studentId.text.trim().isEmpty) {
          throw 'Name and Student ID are required.';
        }
        await Db.registerStudent(
          name: _name.text.trim(),
          studentId: _studentId.text.trim(),
          hall: _hall,
          email: _email.text.trim().toLowerCase(),
          password: _pass.text,
        );
      } else {
        await Db.signIn(
          email: _email.text.trim().toLowerCase(),
          password: _pass.text,
          wantRole: widget.role,
        );
      }
      if (mounted) Navigator.pop(context); // AuthGate routes by role.
    } catch (e) {
      setState(() => _msg = authErrorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _isRegister
        ? 'Register — Student'
        : 'Login — ${widget.role == 'admin' ? 'Admin' : 'Student'}';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_isRegister) ...[
            TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Full name')),
            TextField(
                controller: _studentId,
                decoration: const InputDecoration(labelText: 'Student ID')),
            DropdownButtonFormField<String>(
              value: _hall,
              decoration: const InputDecoration(labelText: 'Hall'),
              items: kHalls
                  .map((h) => DropdownMenuItem(value: h, child: Text(h)))
                  .toList(),
              onChanged: (v) => setState(() => _hall = v ?? kHalls.first),
            ),
          ],
          TextField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email')),
          TextField(
              controller: _pass,
              obscureText: true,
              decoration: const InputDecoration(
                  labelText: 'Password (at least 6 characters)')),
          if (_msg.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_msg, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: Text(_busy
                ? 'Please wait…'
                : (_isRegister ? 'Create account' : 'Login')),
          ),
        ],
      ),
    );
  }
}
