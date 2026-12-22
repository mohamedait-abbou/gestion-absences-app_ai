import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences/models/models.dart';
import 'package:gestion_absences/ui/auth/login_screen.dart';
import 'package:gestion_absences/ui/common.dart';
import 'package:gestion_absences/ui/prof/appel_vocal_screen.dart';
import 'package:gestion_absences/ui/prof/video_appel_screen.dart';
import 'package:gestion_absences/ui/theme.dart';

Widget _enveloppe(Widget enfant, {bool sombre = false}) => MaterialApp(
  theme: AppTheme.clair(),
  darkTheme: AppTheme.sombre(),
  themeMode: sombre ? ThemeMode.dark : ThemeMode.light,
  home: enfant,
);

const _etudiants = [
  AppUser(
    id: '1',
    nom: 'Amrani',
    prenom: 'Yassine',
    email: 'y.amrani@ecole.ma',
    role: Role.etudiant,
    groupeId: 'g1',
  ),
  AppUser(
    id: '2',
    nom: 'El Fassi',
    prenom: 'Omar',
    email: 'o.elfassi@ecole.ma',
    role: Role.etudiant,
    groupeId: 'g1',
  ),
  AppUser(
    id: '3',
    nom: 'Benali',
    prenom: 'Karim',
    email: 'k.benali@ecole.ma',
    role: Role.etudiant,
    groupeId: 'g1',
  ),
];

const _seance = Seance(
  id: 's1',
  matiereId: 'm1',
  groupeId: 'g1',
  profId: 'p1',
  date: '2026-12-22',
  heureDebut: '08:00',
  heureFin: '10:00',
  matiereNom: 'Java',
  groupeNom: 'GI-2A',
);

void main() {
  for (final taille in const [Size(360, 800), Size(320, 640)]) {
    for (final sombre in const [false, true]) {
      final mode = sombre ? 'sombre' : 'clair';
      testWidgets(
        'écran de connexion sans débordement (${taille.width.toInt()}x${taille.height.toInt()}, $mode)',
        (tester) async {
          tester.view.physicalSize = taille * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _enveloppe(const LoginScreen(), sombre: sombre),
          );
          await tester.pumpAndSettle();
          expect(find.text('Gestion des absences'), findsOneWidget);
          expect(find.text('Se connecter'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );

      testWidgets(
        'appel par voix sans débordement (${taille.width.toInt()}x${taille.height.toInt()}, $mode)',
        (tester) async {
          tester.view.physicalSize = taille * 2;
          tester.view.devicePixelRatio = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            _enveloppe(
              const AppelVocalScreen(
                seance: _seance,
                etudiants: _etudiants,
                absentsInitiaux: {},
              ),
              sombre: sombre,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Appel par voix'), findsOneWidget);
          expect(find.text('Terminer'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Cocher un étudiant comme absent puis vérifier le compteur.
          await tester.drag(find.byType(ListView).first, const Offset(0, -700));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.text('Omar El Fassi'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Omar El Fassi'));
          await tester.pumpAndSettle();
          final caseOmar = tester.widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'Omar El Fassi'),
          );
          expect(caseOmar.value, isTrue);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }

  testWidgets('changer le mot de passe sans débordement', (tester) async {
    tester.view.physicalSize = const Size(360, 800) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _enveloppe(const ChangerMotDePasseScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Enregistrer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('appel vidéo IA sans débordement', (tester) async {
    tester.view.physicalSize = const Size(360, 800) * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _enveloppe(
        const VideoAppelScreen(seance: _seance, etudiants: _etudiants),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Appel par vidéo (IA)'), findsOneWidget);
    expect(find.text('Analyser la vidéo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
