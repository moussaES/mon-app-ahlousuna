import 'package:flutter/material.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'services/api_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService.instance.init();
  runApp(const AhlouSunaApp());
}

class AhlouSunaApp extends StatefulWidget {
  const AhlouSunaApp({super.key});

  @override
  State<AhlouSunaApp> createState() => _AhlouSunaAppState();
}

class _AhlouSunaAppState extends State<AhlouSunaApp> {
  bool _authenticated = ApiService.instance.hasToken;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Ahlou Suna',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: _authenticated
          ? MainShell(onLogout: () => setState(() => _authenticated = false))
          : LoginScreen(onLoggedIn: () => setState(() => _authenticated = true)),
    );
  }
}
