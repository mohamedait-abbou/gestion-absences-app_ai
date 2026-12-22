import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/app_state.dart';
import '../models/models.dart';
import 'auth/login_screen.dart';
import 'admin/admin_home.dart';
import 'prof/prof_home.dart';
import 'etudiant/etudiant_home.dart';
import 'theme.dart';

class AbsencesAppRoot extends StatelessWidget {
  const AbsencesAppRoot({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestion des absences',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.clair(),
      darkTheme: AppTheme.sombre(),
      themeMode: ThemeMode.system,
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
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(
                width: 42,
                height: 42,
                child: CircularProgressIndicator(strokeWidth: 3.5),
              ),
              const SizedBox(height: 18),
              Text(
                'Chargement de votre espace…',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      );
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
