import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences/models/models.dart';

void main() {
  test('Firestore role values round-trip', () {
    for (final role in Role.values) {
      expect(roleFromString(roleToString(role)), role);
    }
  });

  test('absence document IDs are stable and deduplicate a session/student pair', () {
    expect(Absence.idPour('session-1', 'student-1'), 'session-1_student-1');
    expect(Absence.idPour('session-1', 'student-1'), Absence.idPour('session-1', 'student-1'));
  });

  test('reclamation statuses preserve Firestore schema strings', () {
    for (final status in StatutReclamation.values) {
      expect(statutReclamationFromString(statutReclamationToString(status)), status);
    }
  });
}
