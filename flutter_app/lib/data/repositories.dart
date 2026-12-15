import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../ia/parametres_ia.dart';
import '../models/models.dart';

/// ----------------------------- Auth (C-01/C-02/C-03)
class AuthRepository {
  final FirebaseAuth auth;
  final FirebaseFirestore db;
  AuthRepository(this.auth, this.db);

  String? get currentUserId => auth.currentUser?.uid;
  Stream<User?> get authState => auth.authStateChanges();

  Future<AppUser> login(String email, String motDePasse) async {
    await auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: motDePasse,
    );
    final user = await currentUserProfile();
    if (user == null) {
      await auth.signOut();
      throw Exception(
        "Ce compte n'a pas de profil. Contactez l'administrateur.",
      );
    }
    await enregistrerJetonFcm();
    return user;
  }

  Future<AppUser?> currentUserProfile() async {
    final uid = currentUserId;
    if (uid == null) return null;
    final snap = await db.collection('users').doc(uid).get();
    if (!snap.exists || snap.data() == null) return null;
    return AppUser.fromMap(snap.id, snap.data()!);
  }

  Future<void> enregistrerJetonFcm() async {
    final uid = currentUserId;
    if (uid == null) return;
    try {
      final jeton = await FirebaseMessaging.instance.getToken();
      if (jeton != null) {
        await db.collection('users').doc(uid).update({'jetonFCM': jeton});
      }
    } catch (_) {}
  }

  Future<void> logout() async {
    final uid = currentUserId;
    if (uid != null) {
      try {
        await db.collection('users').doc(uid).update({'jetonFCM': null});
      } catch (_) {}
    }
    await auth.signOut();
  }

  Future<void> changerMotDePasse(String ancien, String nouveau) async {
    final user = auth.currentUser;
    if (user == null) throw Exception('Non connecté');
    final email = user.email;
    if (email == null) throw Exception('Compte sans email');
    final cred = EmailAuthProvider.credential(email: email, password: ancien);
    await user.reauthenticateWithCredential(cred);
    await user.updatePassword(nouveau);
  }

  Future<void> envoyerEmailReinitialisation(String email) async {
    await auth.sendPasswordResetEmail(email: email.trim());
  }

  /// Crée un compte Auth SANS déconnecter l'admin (instance Firebase secondaire).
  Future<String> creerCompteAuth(String email, String motDePasse) async {
    final primaire = Firebase.app();
    FirebaseApp secondaire;
    try {
      secondaire = Firebase.app('creation-comptes');
    } catch (_) {
      secondaire = await Firebase.initializeApp(
        name: 'creation-comptes',
        options: primaire.options,
      );
    }
    final auth2 = FirebaseAuth.instanceFor(app: secondaire);
    try {
      final cred = await auth2.createUserWithEmailAndPassword(
        email: email.trim(),
        password: motDePasse,
      );
      final uid = cred.user?.uid;
      if (uid == null) throw Exception('Création du compte impossible');
      return uid;
    } finally {
      await auth2.signOut();
    }
  }
}

/// ----------------------------- Users (A-01/A-02)
class UserRepository {
  final FirebaseFirestore db;
  final AuthRepository authRepo;
  UserRepository(this.db, this.authRepo);

  Stream<List<AppUser>> observerTous() => db
      .collection('users')
      .orderBy('nom')
      .snapshots()
      .map((s) => s.docs.map((d) => AppUser.fromMap(d.id, d.data())).toList());

  Future<AppUser?> getById(String id) async {
    final d = await db.collection('users').doc(id).get();
    if (!d.exists || d.data() == null) return null;
    return AppUser.fromMap(d.id, d.data()!);
  }

  /// Création compte + profil Firestore. L'UID Auth = ID du document Firestore.
  Future<String> creer({
    required String nom,
    required String prenom,
    required String email,
    required String motDePasse,
    required Role role,
    String? groupeId,
  }) async {
    final uid = await authRepo.creerCompteAuth(email, motDePasse);
    final user = AppUser(
      id: uid,
      nom: nom.trim(),
      prenom: prenom.trim(),
      email: email.trim(),
      role: role,
      groupeId: groupeId,
    );
    await db.collection('users').doc(uid).set(user.toMap());
    return uid;
  }

  Future<void> modifier({
    required String id,
    required String nom,
    required String prenom,
    required String email,
    required Role role,
    String? groupeId,
  }) async {
    await db.collection('users').doc(id).update({
      'nom': nom.trim(),
      'prenom': prenom.trim(),
      'email': email.trim(),
      'role': roleToString(role),
      'groupeId': groupeId,
    });
  }

  Future<void> supprimer(String id) async {
    // Le document Firestore est supprimé ; la Cloud Function `supprimerCompte` supprime Auth + données visage.
    await db.collection('users').doc(id).delete();
  }

  /// Crée plusieurs comptes (import CSV). Renvoie (réussis, erreurs).
  Future<(int, List<String>)> importerCsv(String contenu) async {
    final lignes = contenu
        .split(RegExp(r'\r?\n'))
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lignes.isEmpty) return (0, <String>['Fichier vide']);
    // détecter entête
    final start =
        lignes.first.toLowerCase().contains('nom') &&
            lignes.first.toLowerCase().contains('email')
        ? 1
        : 0;
    int ok = 0;
    final erreurs = <String>[];
    for (var i = start; i < lignes.length; i++) {
      final parts = lignes[i]
          .split(RegExp(r'[;,]'))
          .map((e) => e.trim())
          .toList();
      if (parts.length < 5) {
        erreurs.add(
          'Ligne ${i + 1}: format invalide (nom;prenom;email;role;motDePasse;groupeId)',
        );
        continue;
      }
      final nom = parts[0];
      final prenom = parts[1];
      final email = parts[2];
      final role = roleFromString(parts[3].toUpperCase());
      final mdp = parts[4];
      final groupeId = parts.length > 5 && parts[5].isNotEmpty
          ? parts[5]
          : null;
      try {
        await creer(
          nom: nom,
          prenom: prenom,
          email: email,
          motDePasse: mdp,
          role: role,
          groupeId: groupeId,
        );
        ok++;
      } catch (e) {
        erreurs.add('Ligne ${i + 1} ($email): $e');
      }
    }
    return (ok, erreurs);
  }
}

/// ----------------------------- Référentiel (A-03)
class ReferentielRepository {
  final FirebaseFirestore db;
  ReferentielRepository(this.db);

  // Groupes
  Stream<List<Groupe>> observerGroupes() => db
      .collection('groupes')
      .orderBy('nom')
      .snapshots()
      .map((s) => s.docs.map((d) => Groupe.fromMap(d.id, d.data())).toList());

  Future<void> enregistrerGroupe({
    String? id,
    required String nom,
    required String filiere,
    required String niveau,
  }) async {
    final data = {
      'nom': nom.trim(),
      'filiere': filiere.trim(),
      'niveau': niveau.trim(),
    };
    if (id == null) {
      await db.collection('groupes').add(data);
    } else {
      await db.collection('groupes').doc(id).set(data, SetOptions(merge: true));
    }
  }

  Future<void> supprimerGroupe(String id) =>
      db.collection('groupes').doc(id).delete();

  // Matieres
  Stream<List<Matiere>> observerMatieres() => db
      .collection('matieres')
      .orderBy('nom')
      .snapshots()
      .map((s) => s.docs.map((d) => Matiere.fromMap(d.id, d.data())).toList());

  Future<void> enregistrerMatiere({
    String? id,
    required String nom,
    String? profId,
    required List<String> groupeIds,
  }) async {
    final data = {'nom': nom.trim(), 'profId': profId, 'groupeIds': groupeIds};
    if (id == null) {
      await db.collection('matieres').add(data);
    } else {
      await db
          .collection('matieres')
          .doc(id)
          .set(data, SetOptions(merge: true));
    }
  }

  Future<void> supprimerMatiere(String id) =>
      db.collection('matieres').doc(id).delete();
}

/// ----------------------------- Séances (A-04)
class SeanceRepository {
  final FirebaseFirestore db;
  SeanceRepository(this.db);

  // Requêtes volontairement simples (un seul filtre, tri côté Dart) : comme la
  // version Kotlin, elles n'exigent aucun index composite dans Firestore.
  Stream<List<Seance>> observerParDate(String date) => db
      .collection('seances')
      .where('date', isEqualTo: date)
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => Seance.fromMap(d.id, d.data())).toList()
              ..sort((a, b) => a.heureDebut.compareTo(b.heureDebut)),
      );

  Stream<List<Seance>> observerPourProf(String profId, String date) => db
      .collection('seances')
      .where('profId', isEqualTo: profId)
      .snapshots()
      .map(
        (s) =>
            s.docs
                .map((d) => Seance.fromMap(d.id, d.data()))
                .where((seance) => seance.date == date)
                .toList()
              ..sort((a, b) => a.heureDebut.compareTo(b.heureDebut)),
      );

  Future<Seance?> getById(String id) async {
    final d = await db.collection('seances').doc(id).get();
    if (!d.exists || d.data() == null) return null;
    return Seance.fromMap(d.id, d.data()!);
  }

  Future<List<Seance>> getPourProf(String profId, String date) async {
    final s = await db
        .collection('seances')
        .where('profId', isEqualTo: profId)
        .get();
    return (s.docs
        .map((d) => Seance.fromMap(d.id, d.data()))
        .where((seance) => seance.date == date)
        .toList()
      ..sort((a, b) => a.heureDebut.compareTo(b.heureDebut)));
  }

  Future<void> enregistrer({
    String? id,
    required String matiereId,
    required String matiereNom,
    required String groupeId,
    required String groupeNom,
    required String profId,
    required String date,
    required String heureDebut,
    required String heureFin,
  }) async {
    final data = {
      'matiereId': matiereId,
      'matiereNom': matiereNom,
      'groupeId': groupeId,
      'groupeNom': groupeNom,
      'profId': profId,
      'date': date,
      'heureDebut': heureDebut,
      'heureFin': heureFin,
      'appelFait': false,
    };
    if (id == null) {
      await db.collection('seances').add(data);
    } else {
      // ne pas écraser appelFait lors d'une modif
      data.remove('appelFait');
      await db.collection('seances').doc(id).set(data, SetOptions(merge: true));
    }
  }

  /// Répétition hebdomadaire sur [nbSemaines] (la séance source incluse).
  Future<void> enregistrerRecurrence({
    required String matiereId,
    required String matiereNom,
    required String groupeId,
    required String groupeNom,
    required String profId,
    required DateTime dateDebut,
    required String heureDebut,
    required String heureFin,
    required int nbSemaines,
  }) async {
    final batch = db.batch();
    for (var i = 0; i < nbSemaines; i++) {
      final d = dateDebut.add(Duration(days: 7 * i));
      final date = _fmtDate(d);
      final ref = db.collection('seances').doc();
      batch.set(ref, {
        'matiereId': matiereId,
        'matiereNom': matiereNom,
        'groupeId': groupeId,
        'groupeNom': groupeNom,
        'profId': profId,
        'date': date,
        'heureDebut': heureDebut,
        'heureFin': heureFin,
        'appelFait': false,
      });
    }
    await batch.commit();
  }

  Future<void> supprimer(String id) =>
      db.collection('seances').doc(id).delete();
}

/// ----------------------------- Absences (P-02/P-04, E-01)
class AbsenceRepository {
  final FirebaseFirestore db;
  AbsenceRepository(this.db);

  static List<Absence> _trierParDateDesc(List<Absence> list) =>
      list..sort((a, b) {
        final parDate = b.date.compareTo(a.date);
        return parDate != 0 ? parDate : b.heureDebut.compareTo(a.heureDebut);
      });

  Stream<List<Absence>> observerPourEtudiant(String etudiantId) => db
      .collection('absences')
      .where('etudiantId', isEqualTo: etudiantId)
      .snapshots()
      .map(
        (s) => _trierParDateDesc(
          s.docs.map((d) => Absence.fromMap(d.id, d.data())).toList(),
        ),
      );

  /// Absences d'un professeur (historique). Filtre simple : aucun index composite.
  Stream<List<Absence>> observerPourProf(String profId) => db
      .collection('absences')
      .where('profId', isEqualTo: profId)
      .snapshots()
      .map(
        (s) => _trierParDateDesc(
          s.docs.map((d) => Absence.fromMap(d.id, d.data())).toList(),
        ),
      );

  /// Absences d'une séance. Le filtre `profId` est requis par les règles de
  /// sécurité quand l'appel est fait par un professeur (sinon permission denied).
  Stream<List<Absence>> observerPourSeance(String seanceId, {String? profId}) {
    var query = db
        .collection('absences')
        .where('seanceId', isEqualTo: seanceId);
    if (profId != null && profId.isNotEmpty) {
      query = query.where('profId', isEqualTo: profId);
    }
    return query.snapshots().map(
      (s) => s.docs.map((d) => Absence.fromMap(d.id, d.data())).toList(),
    );
  }

  Stream<List<Absence>> observerToutes() => db
      .collection('absences')
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map((d) => Absence.fromMap(d.id, d.data())).toList());

  Future<List<Absence>> getPourEtudiant(String etudiantId) async {
    final s = await db
        .collection('absences')
        .where('etudiantId', isEqualTo: etudiantId)
        .get();
    return _trierParDateDesc(
      s.docs.map((d) => Absence.fromMap(d.id, d.data())).toList(),
    );
  }

  /// Enregistre l'appel validé : une ligne par absent. Les étudiants présents ne sont pas stockés.
  /// On remplace les absences existantes de la séance (refaire l'appel = correction).
  Future<void> enregistrerAppel({
    required Seance seance,
    required List<AppUser> absents,
    required ModeSaisie mode,
  }) async {
    final batch = db.batch();
    // supprimer les anciennes absences de cette séance. On filtre aussi sur le
    // prof : les règles Firestore l'exigent pour un professeur.
    final existantes = await db
        .collection('absences')
        .where('seanceId', isEqualTo: seance.id)
        .where('profId', isEqualTo: seance.profId)
        .get();
    for (final d in existantes.docs) {
      batch.delete(d.reference);
    }
    for (final e in absents) {
      final id = Absence.idPour(seance.id, e.id);
      final ref = db.collection('absences').doc(id);
      batch.set(ref, {
        'seanceId': seance.id,
        'etudiantId': e.id,
        'statut': 'ABSENT',
        'mode': modeToString(mode),
        'profId': seance.profId,
        'groupeId': seance.groupeId,
        'matiereId': seance.matiereId,
        'matiereNom': seance.matiereNom,
        'date': seance.date,
        'heureDebut': seance.heureDebut,
        'etudiantNom': e.nomComplet,
      });
    }
    // marquer la séance comme faite
    batch.update(db.collection('seances').doc(seance.id), {'appelFait': true});
    await batch.commit();
  }

  Future<void> marquerJustifiee(
    String absenceId, {
    bool justifie = true,
  }) async {
    await db.collection('absences').doc(absenceId).update({
      'statut': justifie ? 'JUSTIFIE' : 'ABSENT',
    });
  }
}

/// ----------------------------- Réclamations (E-03/E-04)
class ReclamationRepository {
  final FirebaseFirestore db;
  final FirebaseStorage storage;
  ReclamationRepository(this.db, this.storage);

  static List<Reclamation> _trierParDateDesc(List<Reclamation> list) =>
      list..sort((a, b) => b.date.compareTo(a.date));

  Stream<List<Reclamation>> observerPourEtudiant(String etudiantId) => db
      .collection('reclamations')
      .where('etudiantId', isEqualTo: etudiantId)
      .snapshots()
      .map(
        (s) => _trierParDateDesc(
          s.docs.map((d) => Reclamation.fromMap(d.id, d.data())).toList(),
        ),
      );

  Stream<List<Reclamation>> observerPourProf(String profId) => db
      .collection('reclamations')
      .where('profId', isEqualTo: profId)
      .snapshots()
      .map(
        (s) => _trierParDateDesc(
          s.docs.map((d) => Reclamation.fromMap(d.id, d.data())).toList(),
        ),
      );

  Future<void> creer({
    required Absence absence,
    required String etudiantNom,
    required String message,
    File? justificatif,
  }) async {
    String? url;
    if (justificatif != null) {
      final ref = storage.ref().child(
        'justificatifs/${absence.etudiantId}/${absence.id}.jpg',
      );
      await ref.putFile(justificatif);
      url = await ref.getDownloadURL();
    }
    await db.collection('reclamations').add({
      'absenceId': absence.id,
      'etudiantId': absence.etudiantId,
      'message': message.trim(),
      'justificatifUrl': url,
      'statut': 'EN_ATTENTE',
      'reponseProf': null,
      'date': DateTime.now().millisecondsSinceEpoch,
      'profId': absence.profId,
      'etudiantNom': etudiantNom,
      'matiereNom': absence.matiereNom,
      'dateAbsence': absence.date,
    });
  }

  /// Réponse du prof : accepte (justifie l'absence) ou refuse.
  Future<void> repondre({
    required Reclamation reclamation,
    required bool accepter,
    String? commentaire,
  }) async {
    final batch = db.batch();
    batch.update(db.collection('reclamations').doc(reclamation.id), {
      'statut': accepter ? 'ACCEPTEE' : 'REFUSEE',
      'reponseProf': (commentaire != null && commentaire.trim().isNotEmpty)
          ? commentaire.trim()
          : null,
    });
    if (accepter && reclamation.absenceId.isNotEmpty) {
      batch.update(db.collection('absences').doc(reclamation.absenceId), {
        'statut': 'JUSTIFIE',
      });
    }
    await batch.commit();
  }
}

/// ----------------------------- Visages (A-05) - embeddings
class FaceRepository {
  final FirebaseFirestore db;
  FaceRepository(this.db);

  /// Stocke les embeddings (liste de vecteurs) dans une sous-collection protégée.
  ///
  /// Firestore n'accepte pas les tableaux de tableaux : chaque vecteur est donc
  /// rangé dans un petit objet `{ v: [...] }`, exactement comme la version Kotlin
  /// (voir app/.../FaceRepository.kt) pour rester compatible avec les données
  /// déjà présentes.
  Future<void> enregistrerVisage(
    String userId,
    List<List<double>> embeddings,
  ) async {
    final ref = db
        .collection('users')
        .doc(userId)
        .collection('prive')
        .doc('visage');
    final batch = db.batch();
    batch.set(ref, {
      'embeddings': embeddings
          .map(
            (vecteur) => {
              'v': vecteur.map((v) => (v as num).toDouble()).toList(),
            },
          )
          .toList(),
      'dimension': embeddings.isEmpty ? 0 : embeddings.first.length,
      'version': ParametresIA.versionVisage,
      'date': FieldValue.serverTimestamp(),
      'consentement': true,
    });
    batch.update(db.collection('users').doc(userId), {
      'visageEnregistre': true,
      'visageVersion': ParametresIA.versionVisage,
    });
    await batch.commit();
  }

  Future<List<List<double>>> getEmbeddings(String userId) async {
    final d = await db
        .collection('users')
        .doc(userId)
        .collection('prive')
        .doc('visage')
        .get();
    if (!d.exists || d.data() == null) return [];
    final data = d.data()!;
    // Les embeddings de version 1 ont été calculés sans alignement des yeux :
    // ils ne sont pas fiables. On les ignore pour éviter les faux positifs ;
    // l'admin doit ré-enregistrer le visage.
    final version = (data['version'] as num?)?.toInt() ?? 0;
    if (version < ParametresIA.versionVisage) return [];
    final raw = data['embeddings'];
    if (raw is! List) return [];
    return raw
        .map<List<double>>((v) {
          // Schéma actuel : { v: [...] }. On tolère aussi une liste directe
          // (ancienne tentative Flutter) pour ne pas bloquer les données existantes.
          final vecteur = v is Map ? v['v'] : v;
          if (vecteur is! List) return <double>[];
          return vecteur.map((x) => (x as num).toDouble()).toList();
        })
        .where((v) => v.isNotEmpty)
        .toList();
  }

  /// Récupère la galerie {etudiantId -> vecteurs} pour une liste d'étudiants.
  Future<Map<String, List<List<double>>>> galeriePourEtudiants(
    List<String> ids,
  ) async {
    final res = <String, List<List<double>>>{};
    for (final id in ids) {
      final e = await getEmbeddings(id);
      if (e.isNotEmpty) res[id] = e;
    }
    return res;
  }
}

String _fmtDate(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String fmtDate(DateTime d) => _fmtDate(d);

String dateFr(String iso) {
  if (iso.isEmpty) return '';
  final p = iso.split('-');
  if (p.length != 3) return iso;
  return '${p[2]}/${p[1]}/${p[0]}';
}
