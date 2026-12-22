/*
 * Modèle de données Firestore (section 8 du cahier des charges).
 * Les 6 collections sont respectées. Quelques champs dénormalisés évitent
 * les jointures (Firestore n'en a pas) et simplifient les règles de sécurité.
 */

enum Role { admin, prof, etudiant }

enum StatutAbsence { absent, justifie }

enum ModeSaisie { manuel, ia, vocal }

enum StatutReclamation { enAttente, acceptee, refusee }

Role roleFromString(String? v) {
  switch (v) {
    case 'PROF':
      return Role.prof;
    case 'ETUDIANT':
      return Role.etudiant;
    case 'ADMIN':
    default:
      return Role.admin;
  }
}

String roleToString(Role r) {
  switch (r) {
    case Role.admin:
      return 'ADMIN';
    case Role.prof:
      return 'PROF';
    case Role.etudiant:
      return 'ETUDIANT';
  }
}

String roleLabel(Role r) {
  switch (r) {
    case Role.admin:
      return 'Administrateur';
    case Role.prof:
      return 'Professeur';
    case Role.etudiant:
      return 'Étudiant';
  }
}

StatutAbsence statutAbsenceFromString(String? v) =>
    v == 'JUSTIFIE' ? StatutAbsence.justifie : StatutAbsence.absent;

String statutAbsenceToString(StatutAbsence s) =>
    s == StatutAbsence.justifie ? 'JUSTIFIE' : 'ABSENT';

ModeSaisie modeFromString(String? v) {
  switch (v) {
    case 'IA':
      return ModeSaisie.ia;
    case 'VOCAL':
      return ModeSaisie.vocal;
    default:
      return ModeSaisie.manuel;
  }
}

String modeToString(ModeSaisie m) {
  switch (m) {
    case ModeSaisie.ia:
      return 'IA';
    case ModeSaisie.vocal:
      return 'VOCAL';
    case ModeSaisie.manuel:
      return 'MANUEL';
  }
}

String modeLabel(ModeSaisie m) {
  switch (m) {
    case ModeSaisie.ia:
      return 'IA';
    case ModeSaisie.vocal:
      return 'Voix';
    case ModeSaisie.manuel:
      return 'Manuel';
  }
}

StatutReclamation statutReclamationFromString(String? v) {
  switch (v) {
    case 'ACCEPTEE':
      return StatutReclamation.acceptee;
    case 'REFUSEE':
      return StatutReclamation.refusee;
    default:
      return StatutReclamation.enAttente;
  }
}

String statutReclamationToString(StatutReclamation s) {
  switch (s) {
    case StatutReclamation.acceptee:
      return 'ACCEPTEE';
    case StatutReclamation.refusee:
      return 'REFUSEE';
    case StatutReclamation.enAttente:
      return 'EN_ATTENTE';
  }
}

String statutReclamationLabel(StatutReclamation s) {
  switch (s) {
    case StatutReclamation.acceptee:
      return 'Acceptée';
    case StatutReclamation.refusee:
      return 'Refusée';
    case StatutReclamation.enAttente:
      return 'En attente';
  }
}

/** Collection `users`. */
class AppUser {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  final Role role;
  final String? groupeId;
  final String? jetonFCM;
  final bool visageEnregistre;
  final int visageVersion;

  const AppUser({
    required this.id,
    this.nom = '',
    this.prenom = '',
    this.email = '',
    this.role = Role.etudiant,
    this.groupeId,
    this.jetonFCM,
    this.visageEnregistre = false,
    this.visageVersion = 0,
  });

  String get nomComplet => '$prenom $nom'.trim();

  factory AppUser.fromMap(String id, Map<String, dynamic> m) => AppUser(
    id: id,
    nom: (m['nom'] ?? '') as String,
    prenom: (m['prenom'] ?? '') as String,
    email: (m['email'] ?? '') as String,
    role: roleFromString(m['role'] as String?),
    groupeId: m['groupeId'] as String?,
    jetonFCM: m['jetonFCM'] as String?,
    visageEnregistre: (m['visageEnregistre'] ?? false) as bool,
    visageVersion: (m['visageVersion'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toMap() => {
    'nom': nom,
    'prenom': prenom,
    'email': email,
    'role': roleToString(role),
    'groupeId': groupeId,
    'jetonFCM': jetonFCM,
    'visageEnregistre': visageEnregistre,
    'visageVersion': visageVersion,
  };
}

/** Collection `groupes`. */
class Groupe {
  final String id;
  final String nom;
  final String filiere;
  final String niveau;
  const Groupe({
    required this.id,
    this.nom = '',
    this.filiere = '',
    this.niveau = '',
  });

  factory Groupe.fromMap(String id, Map<String, dynamic> m) => Groupe(
    id: id,
    nom: (m['nom'] ?? '') as String,
    filiere: (m['filiere'] ?? '') as String,
    niveau: (m['niveau'] ?? '') as String,
  );

  Map<String, dynamic> toMap() => {
    'nom': nom,
    'filiere': filiere,
    'niveau': niveau,
  };

  String get label => [
    nom,
    if (filiere.isNotEmpty) filiere,
    if (niveau.isNotEmpty) niveau,
  ].join(' · ');
}

/** Collection `matieres`. */
class Matiere {
  final String id;
  final String nom;
  final String? profId;
  final List<String> groupeIds;
  const Matiere({
    required this.id,
    this.nom = '',
    this.profId,
    this.groupeIds = const [],
  });

  factory Matiere.fromMap(String id, Map<String, dynamic> m) => Matiere(
    id: id,
    nom: (m['nom'] ?? '') as String,
    profId: m['profId'] as String?,
    groupeIds: List<String>.from((m['groupeIds'] ?? const []) as List),
  );

  Map<String, dynamic> toMap() => {
    'nom': nom,
    'profId': profId,
    'groupeIds': groupeIds,
  };
}

/** Collection `seances`. date yyyy-MM-dd, heures HH:mm. */
class Seance {
  final String id;
  final String matiereId;
  final String groupeId;
  final String profId;
  final String date;
  final String heureDebut;
  final String heureFin;
  final bool appelFait;
  final String matiereNom;
  final String groupeNom;

  const Seance({
    required this.id,
    this.matiereId = '',
    this.groupeId = '',
    this.profId = '',
    this.date = '',
    this.heureDebut = '',
    this.heureFin = '',
    this.appelFait = false,
    this.matiereNom = '',
    this.groupeNom = '',
  });

  factory Seance.fromMap(String id, Map<String, dynamic> m) => Seance(
    id: id,
    matiereId: (m['matiereId'] ?? '') as String,
    groupeId: (m['groupeId'] ?? '') as String,
    profId: (m['profId'] ?? '') as String,
    date: (m['date'] ?? '') as String,
    heureDebut: (m['heureDebut'] ?? '') as String,
    heureFin: (m['heureFin'] ?? '') as String,
    appelFait: (m['appelFait'] ?? false) as bool,
    matiereNom: (m['matiereNom'] ?? '') as String,
    groupeNom: (m['groupeNom'] ?? '') as String,
  );

  Map<String, dynamic> toMap() => {
    'matiereId': matiereId,
    'groupeId': groupeId,
    'profId': profId,
    'date': date,
    'heureDebut': heureDebut,
    'heureFin': heureFin,
    'appelFait': appelFait,
    'matiereNom': matiereNom,
    'groupeNom': groupeNom,
  };

  String get creneau => '$heureDebut - $heureFin';
}

/** Collection `absences` : une ligne par absence enregistrée. */
class Absence {
  final String id;
  final String seanceId;
  final String etudiantId;
  final StatutAbsence statut;
  final ModeSaisie mode;
  final String profId;
  final String groupeId;
  final String matiereId;
  final String matiereNom;
  final String date;
  final String heureDebut;
  final String etudiantNom;

  const Absence({
    required this.id,
    this.seanceId = '',
    this.etudiantId = '',
    this.statut = StatutAbsence.absent,
    this.mode = ModeSaisie.manuel,
    this.profId = '',
    this.groupeId = '',
    this.matiereId = '',
    this.matiereNom = '',
    this.date = '',
    this.heureDebut = '',
    this.etudiantNom = '',
  });

  static String idPour(String seanceId, String etudiantId) =>
      '${seanceId}_$etudiantId';

  factory Absence.fromMap(String id, Map<String, dynamic> m) => Absence(
    id: id,
    seanceId: (m['seanceId'] ?? '') as String,
    etudiantId: (m['etudiantId'] ?? '') as String,
    statut: statutAbsenceFromString(m['statut'] as String?),
    mode: modeFromString(m['mode'] as String?),
    profId: (m['profId'] ?? '') as String,
    groupeId: (m['groupeId'] ?? '') as String,
    matiereId: (m['matiereId'] ?? '') as String,
    matiereNom: (m['matiereNom'] ?? '') as String,
    date: (m['date'] ?? '') as String,
    heureDebut: (m['heureDebut'] ?? '') as String,
    etudiantNom: (m['etudiantNom'] ?? '') as String,
  );

  Map<String, dynamic> toMap() => {
    'seanceId': seanceId,
    'etudiantId': etudiantId,
    'statut': statutAbsenceToString(statut),
    'mode': modeToString(mode),
    'profId': profId,
    'groupeId': groupeId,
    'matiereId': matiereId,
    'matiereNom': matiereNom,
    'date': date,
    'heureDebut': heureDebut,
    'etudiantNom': etudiantNom,
  };
}

/** Collection `reclamations`. */
class Reclamation {
  final String id;
  final String absenceId;
  final String etudiantId;
  final String message;
  final String? justificatifUrl;
  final StatutReclamation statut;
  final String? reponseProf;
  final int date;
  final String profId;
  final String etudiantNom;
  final String matiereNom;
  final String dateAbsence;

  const Reclamation({
    required this.id,
    this.absenceId = '',
    this.etudiantId = '',
    this.message = '',
    this.justificatifUrl,
    this.statut = StatutReclamation.enAttente,
    this.reponseProf,
    this.date = 0,
    this.profId = '',
    this.etudiantNom = '',
    this.matiereNom = '',
    this.dateAbsence = '',
  });

  factory Reclamation.fromMap(String id, Map<String, dynamic> m) => Reclamation(
    id: id,
    absenceId: (m['absenceId'] ?? '') as String,
    etudiantId: (m['etudiantId'] ?? '') as String,
    message: (m['message'] ?? '') as String,
    justificatifUrl: m['justificatifUrl'] as String?,
    statut: statutReclamationFromString(m['statut'] as String?),
    reponseProf: m['reponseProf'] as String?,
    date: (m['date'] ?? 0) is int
        ? (m['date'] ?? 0) as int
        : ((m['date'] ?? 0) as num).toInt(),
    profId: (m['profId'] ?? '') as String,
    etudiantNom: (m['etudiantNom'] ?? '') as String,
    matiereNom: (m['matiereNom'] ?? '') as String,
    dateAbsence: (m['dateAbsence'] ?? '') as String,
  );

  Map<String, dynamic> toMap() => {
    'absenceId': absenceId,
    'etudiantId': etudiantId,
    'message': message,
    'justificatifUrl': justificatifUrl,
    'statut': statutReclamationToString(statut),
    'reponseProf': reponseProf,
    'date': date,
    'profId': profId,
    'etudiantNom': etudiantNom,
    'matiereNom': matiereNom,
    'dateAbsence': dateAbsence,
  };
}
