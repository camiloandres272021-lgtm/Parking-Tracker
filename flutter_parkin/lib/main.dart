import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'screens/auth_screen.dart';
import 'screens/home_shell.dart';

void main() => runApp(
      ChangeNotifierProvider(create: (_) => AuthProvider(), child: const ParkingApp()),
    );

class ParkingApp extends StatelessWidget {
  const ParkingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Parking Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1D4ED8),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF1D4ED8),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: Consumer<AuthProvider>(
        builder: (_, auth, __) {
          if (auth.cargando) {
            return const Scaffold(body: Center(child: CircularProgressIndicator()));
          }
          return auth.autenticado ? const HomeShell() : const AuthScreen();
        },
      ),
    );
  }
}
