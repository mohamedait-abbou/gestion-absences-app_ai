import 'package:flutter/foundation.dart';
import '../models/models.dart';
import '../models/resultat_appel.dart';
import 'repositories.dart';

/// État global minimal (équivalent ServiceLocator + session).
class AppState extends ChangeNotifier {
  final AuthRepository auth;
  final UserRepository users;
  final ReferentielRepository referentiel;
  final SeanceRepository seances;
  final AbsenceRepository absences;
  final ReclamationRepository reclamations;
  final FaceRepository faces;

  AppUser? session;
  ResultatAppel? resultatAppelEnAttente;
  bool loadingSession = true;

  AppState({
    required this.auth,
    required this.users,
    required this.referentiel,
    required this.seances,
    required this.absences,
    required this.reclamations,
    required this.faces,
  });

  Future<void> bootstrap() async {
    loadingSession = true;
    notifyListeners();
    try {
      if (auth.currentUserId != null) {
        session = await auth.currentUserProfile();
        if (session != null) {
          await auth.enregistrerJetonFcm();
        }
      } else {
        session = null;
      }
    } catch (_) {
      session = null;
    }
    loadingSession = false;
    notifyListeners();
  }

  void setSession(AppUser? u) {
    session = u;
    notifyListeners();
  }

  void setResultatAppel(ResultatAppel? r) {
    resultatAppelEnAttente = r;
    notifyListeners();
  }

  Future<void> logout() async {
    await auth.logout();
    session = null;
    notifyListeners();
  }
}
