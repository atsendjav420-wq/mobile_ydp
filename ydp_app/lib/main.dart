import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'services/auth_service.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://gxoyvzexulnevvqkoypd.supabase.co',
    anonKey: 'sb_publishable_Lvs2YytKvD65JFmhB0oTSw_At9hyZNl',
  );
  runApp(
    ChangeNotifierProvider(create: (_) => AuthService(), child: const App()),
  );
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    return MaterialApp(
      title: 'YDP',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: kTeal, useMaterial3: true),
      home: auth.loading
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : auth.profile == null
              ? const LoginScreen()
              : MainShell(),
    );
  }
}