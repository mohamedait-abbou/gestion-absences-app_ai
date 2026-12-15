import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../models/models.dart';
import 'auth/login_screen.dart';
import 'admin/admin_home.dart';
import 'prof/prof_home.dart';
import 'etudiant/etudiant_home.dart';

class AbsencesAppRoot extends StatelessWidget {
  const AbsencesAppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1565C0)),
      useMaterial3: true,
      inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
    );
    return MaterialApp(
      title: 'Gestion des absences',
      debugShowCheckedModeBanner: false,
      theme: theme,
      home: const _Gate(),
    );
  }
}

class _Gate extends StatelessWidget {
  const _Gate();

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    if (app.loadingSession) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final user = app.session;
    if (user == null) return const LoginScreen();
    switch (user.role) {
      case Role.admin:
        return const AdminHomeScreen();
      case Role.prof:
        return const ProfHomeScreen();
      case Role.etudiant:
        return const EtudiantHomeScreen();
    }
  }
}
