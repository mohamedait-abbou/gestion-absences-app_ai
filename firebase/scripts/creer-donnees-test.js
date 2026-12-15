/**
 * Crée le jeu de comptes et de données de test (livrable "comptes de test") :
 *   1 administrateur, 2 professeurs, 6 étudiants, 2 groupes, 3 matières, des séances.
 *
 * C'est aussi la façon la plus simple de créer le PREMIER administrateur
 * (l'application ne permet pas de s'inscrire soi-même).
 *
 * Utilisation (depuis le dossier firebase/scripts) :
 *   1. Console Firebase > Paramètres du projet > Comptes de service >
 *      "Générer une nouvelle clé privée" -> enregistrer le fichier sous
 *      firebase/scripts/service-account.json  (NE PAS le partager ni le mettre sur GitHub)
 *   2. npm install
 *   3. node creer-donnees-test.js
 *
 * Le script peut être relancé : il réutilise les comptes qui existent déjà.
 */
const admin = require("firebase-admin");
const path = require("path");

admin.initializeApp({
  credential: admin.credential.cert(require(path.join(__dirname, "service-account.json"))),
});
const auth = admin.auth();
const db = admin.firestore();

const MOT_DE_PASSE = process.env.MOT_DE_PASSE;
if (!MOT_DE_PASSE || MOT_DE_PASSE.length < 8) {
  console.error(
    "Définissez un mot de passe de test via la variable d'environnement MOT_DE_PASSE " +
      "(8 caractères minimum), par exemple :\n" +
      "  MOT_DE_PASSE='un-mot-de-passe-de-test' node creer-donnees-test.js"
  );
  process.exit(1);
}

async function compte(email, prenom, nom, role, groupeId = null) {
  let uid;
  try {
    uid = (await auth.getUserByEmail(email)).uid;
  } catch {
    uid = (await auth.createUser({ email, password: MOT_DE_PASSE, displayName: `${prenom} ${nom}` })).uid;
  }
  await db.collection("users").doc(uid).set(
    { nom, prenom, email, role, groupeId, visageEnregistre: false },
    { merge: true }
  );
  console.log(`  ${role.padEnd(8)} ${email}`);
  return uid;
}

function jour(decalage) {
  const d = new Date();
  d.setDate(d.getDate() + decalage);
  return d.toISOString().slice(0, 10);
}

async function main() {
  console.log("Groupes…");
  await db.collection("groupes").doc("gi2a").set({ nom: "GI-2A", filiere: "Génie informatique", niveau: "2e année" });
  await db.collection("groupes").doc("gi2b").set({ nom: "GI-2B", filiere: "Génie informatique", niveau: "2e année" });

  console.log(`Comptes (mot de passe : ${MOT_DE_PASSE})…`);
  await compte("admin@ecole.ma", "Admin", "Principal", "ADMIN");
  const prof1 = await compte("prof.java@ecole.ma", "Karim", "Benali", "PROF");
  const prof2 = await compte("prof.reseaux@ecole.ma", "Salma", "Idrissi", "PROF");
  const etudiants = [
    ["etudiant1@ecole.ma", "Yassine", "Amrani", "gi2a"],
    ["etudiant2@ecole.ma", "Imane", "Chaoui", "gi2a"],
    ["etudiant3@ecole.ma", "Omar", "El Fassi", "gi2a"],
    ["etudiant4@ecole.ma", "Sara", "Tazi", "gi2a"],
    ["etudiant5@ecole.ma", "Mehdi", "Alaoui", "gi2b"],
    ["etudiant6@ecole.ma", "Nada", "Berrada", "gi2b"],
  ];
  for (const [email, prenom, nom, g] of etudiants) await compte(email, prenom, nom, "ETUDIANT", g);

  console.log("Matières…");
  const matieres = [
    { id: "java", nom: "Java", profId: prof1, groupeIds: ["gi2a", "gi2b"] },
    { id: "reseaux", nom: "Réseaux", profId: prof2, groupeIds: ["gi2a"] },
    { id: "maths", nom: "Maths", profId: prof1, groupeIds: ["gi2a"] },
  ];
  for (const m of matieres) {
    const { id, ...data } = m;
    await db.collection("matieres").doc(id).set(data);
  }

  console.log("Séances (hier, aujourd'hui, demain)…");
  const groupesNoms = { gi2a: "GI-2A", gi2b: "GI-2B" };
  const creneaux = [
    { matiere: matieres[0], groupe: "gi2a", debut: "08:30", fin: "10:30" },
    { matiere: matieres[1], groupe: "gi2a", debut: "10:45", fin: "12:45" },
    { matiere: matieres[0], groupe: "gi2b", debut: "14:00", fin: "16:00" },
    { matiere: matieres[2], groupe: "gi2a", debut: "16:15", fin: "18:15" },
  ];
  for (const decalage of [-1, 0, 1]) {
    for (const c of creneaux) {
      const id = `${c.matiere.id}_${c.groupe}_${jour(decalage)}_${c.debut.replace(":", "")}`;
      await db.collection("seances").doc(id).set({
        matiereId: c.matiere.id,
        groupeId: c.groupe,
        profId: c.matiere.profId,
        date: jour(decalage),
        heureDebut: c.debut,
        heureFin: c.fin,
        appelFait: false,
        matiereNom: c.matiere.nom,
        groupeNom: groupesNoms[c.groupe],
      }, { merge: true });
    }
  }
  console.log("Terminé.");
}

main().then(() => process.exit(0)).catch((e) => {
  console.error(e);
  process.exit(1);
});
