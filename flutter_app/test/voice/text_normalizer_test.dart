import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences/voice/text_normalizer.dart';

void main() {
  test('normalise accents, casse et ponctuation', () {
    expect(
      TextNormalizer.normaliser('  Yâssine  AMRANI, présent ! '),
      'yassine amrani present',
    );
  });

  test('détecte une absence', () {
    expect(TextNormalizer.statut('Omar est absent'), isTrue);
    expect(TextNormalizer.statut("Il n'est pas là"), isTrue);
  });

  test('détecte une présence', () {
    expect(TextNormalizer.statut('Sara présente'), isFalse);
  });

  test('sans mot-clé, le statut est inconnu', () {
    expect(TextNormalizer.statut('Yassine Amrani'), isNull);
  });

  test('les mots vides sont ignorés', () {
    expect(TextNormalizer.estMotIgnore('absent'), isTrue);
    expect(TextNormalizer.estMotIgnore('yassine'), isFalse);
  });
}
