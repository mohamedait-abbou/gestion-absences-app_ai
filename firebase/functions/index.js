/**
 * Cloud Functions de l'application Gestion des absences.
 *
 * Pourquoi côté serveur ? Un téléphone ne peut pas envoyer de notification push
 * à un autre téléphone de façon sûre (il faudrait embarquer la clé du serveur
 * dans l'APK). Ces fonctions réagissent aux écritures dans Firestore.
 *
 *  - notifierAbsence          : absence créée  -> notification à l'étudiant (E-02) + alerte de seuil (E-05)
 *  - notifierNouvelleReclamation : réclamation créée -> notification au professeur
 *  - notifierReponseReclamation  : réclamation traitée -> notification à l'étudiant (E-04)
 *  - supprimerCompte          : profil supprimé -> suppression du compte Auth et des données de visage
 *
 * Nécessite le forfait Blaze (paiement à l'usage ; le quota gratuit suffit largement pour un projet).
 */
const { setGlobalOptions } = require("firebase-functions/v2");
const { onDocumentCreated, onDocumentUpdated, onDocumentDeleted } = require("firebase-functions/v2/firestore");
const { logger } = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();
setGlobalOptions({ region: "europe-west1", maxInstances: 5 });

const db = admin.firestore();

/** Seuil d'alerte d'absences non justifiées (même valeur que SEUIL_ABSENCES dans l'app). */
const SEUIL_ABSENCES = 5;

/** Envoie une notification à un utilisateur ; supprime son jeton s'il n'est plus valide. */
async function notifier(userId, titre, texte) {
  const snap = await db.collection("users").doc(userId).get();
  const jeton = snap.exists ? snap.get("jetonFCM") : null;
  if (!jeton) {
    logger.info(`Pas de jeton FCM pour ${userId}, notification ignorée`);
    return;
  }
  try {
    await admin.messaging().send({
      token: jeton,
      notification: { title: titre, body: texte },
      data: { titre, texte },
      android: { priority: "high", notification: { channelId: "absences" } },
    });
  } catch (e) {
    logger.warn(`Envoi impossible à ${userId} : ${e.code}`);
    if (e.code === "messaging/registration-token-not-registered" || e.code === "messaging/invalid-registration-token") {
      await db.collection("users").doc(userId).update({ jetonFCM: null });
    }
  }
}

function dateFr(iso) {
  if (!iso) return "";
  const [a, m, j] = iso.split("-");
  return `${j}/${m}/${a}`;
}

// E-02 + E-05
exports.notifierAbsence = onDocumentCreated("absences/{absenceId}", async (event) => {
  const absence = event.data?.data();
  if (!absence) return;

  await notifier(
    absence.etudiantId,
    "Absence enregistrée",
    `Vous avez été marqué absent en ${absence.matiereNom} le ${dateFr(absence.date)} à ${absence.heureDebut}. ` +
      "Vous pouvez envoyer une réclamation depuis l'application."
  );

  const nonJustifiees = await db
    .collection("absences")
    .where("etudiantId", "==", absence.etudiantId)
    .where("statut", "==", "ABSENT")
    .count()
    .get();
  const total = nonJustifiees.data().count;
  if (total >= SEUIL_ABSENCES) {
    await notifier(
      absence.etudiantId,
      "Seuil d'absences atteint",
      `Vous avez ${total} absences non justifiées (seuil : ${SEUIL_ABSENCES}). Pensez à régulariser votre situation.`
    );
  }
});

exports.notifierNouvelleReclamation = onDocumentCreated("reclamations/{id}", async (event) => {
  const r = event.data?.data();
  if (!r || !r.profId) return;
  await notifier(
    r.profId,
    "Nouvelle réclamation",
    `${r.etudiantNom} conteste son absence en ${r.matiereNom} du ${dateFr(r.dateAbsence)}.`
  );
});

// E-04
exports.notifierReponseReclamation = onDocumentUpdated("reclamations/{id}", async (event) => {
  const avant = event.data?.before.data();
  const apres = event.data?.after.data();
  if (!avant || !apres || avant.statut === apres.statut || apres.statut === "EN_ATTENTE") return;
  const verdict = apres.statut === "ACCEPTEE" ? "acceptée : votre absence est justifiée" : "refusée";
  const commentaire = apres.reponseProf ? ` Commentaire : « ${apres.reponseProf} »` : "";
  await notifier(
    apres.etudiantId,
    "Réponse à votre réclamation",
    `Votre réclamation (${apres.matiereNom}, ${dateFr(apres.dateAbsence)}) a été ${verdict}.${commentaire}`
  );
});

// Suppression d'un compte par l'administrateur (A-01)
exports.supprimerCompte = onDocumentDeleted("users/{uid}", async (event) => {
  const uid = event.params.uid;
  await db.collection("users").doc(uid).collection("prive").doc("visage").delete().catch(() => {});
  try {
    await admin.auth().deleteUser(uid);
    logger.info(`Compte Auth ${uid} supprimé`);
  } catch (e) {
    logger.warn(`Suppression du compte Auth ${uid} impossible : ${e.code}`);
  }
});
