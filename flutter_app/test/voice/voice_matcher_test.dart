import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences/models/models.dart';
import 'package:gestion_absences/voice/voice_matcher.dart';

AppUser _etudiant(String id, String prenom, String nom) => AppUser(
  id: id,
  prenom: prenom,
  nom: nom,
  email: '$id@ecole.ma',
  role: Role.etudiant,
  groupeId: 'gi2b',
);

void main() {
  final etudiants = [
    _etudiant('yassine', 'Yassine', 'Amrani'),
    _etudiant('omar', 'Omar', 'El Fassi'),
    _etudiant('sara', 'Sara', 'Tazi'),
    _etudiant('nada', 'Nada', 'Berrada'),
  ];

  test('reconnaît un nom complet exact', () {
    final resultat = VoiceMatcher.analyser('Yassine Amrani', etudiants);
    expect(resultat.meilleur?.etudiant.id, 'yassine');
    expect(resultat.meilleur!.score, greaterThan(0.95));
    expect(resultat.absent, isNull);
    expect(resultat.ambigu, isFalse);
  });

  test('tolère une faute de transcription', () {
    final resultat = VoiceMatcher.analyser('Yasine Amrani', etudiants);
    expect(resultat.meilleur?.etudiant.id, 'yassine');
    expect(resultat.meilleur!.score, greaterThan(0.8));
  });

  test('comprend le mot absent', () {
    final resultat = VoiceMatcher.analyser('absent Omar El Fassi', etudiants);
    expect(resultat.meilleur?.etudiant.id, 'omar');
    expect(resultat.absent, isTrue);
  });

  test('reconnaît un prénom seul', () {
    final resultat = VoiceMatcher.analyser('Sara', etudiants);
    expect(resultat.meilleur?.etudiant.id, 'sara');
    expect(resultat.meilleur!.score, greaterThan(0.9));
  });

  test('signale une ambiguïté entre deux noms proches', () {
    final proches = [
      _etudiant('a', 'Ali', 'Amrani'),
      _etudiant('b', 'Alia', 'Amrani'),
    ];
    final resultat = VoiceMatcher.analyser('Amrani', proches);
    expect(resultat.ambigu, isTrue);
  });

  test('ne propose rien pour un texte vide', () {
    final resultat = VoiceMatcher.analyser('', etudiants);
    expect(resultat.candidats, isEmpty);
  });
}
