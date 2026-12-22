<div align="center">

# 🎓 Gestion des Absences

**L'appel et le suivi des absences, automatisés sur Android — avec reconnaissance faciale vidéo et appel par la voix.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.9%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore%20%7C%20FCM-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com)
[![Android](https://img.shields.io/badge/Android-8.0%2B-3DDC84?logo=android&logoColor=white)](https://www.android.com)
[![Tests](https://img.shields.io/badge/tests-29%20passing-brightgreen)](#-tests--qualité)
[![IA embarquée](https://img.shields.io/badge/IA-100%25%20sur%20le%20téléphone-6D28D9)](flutter_app/lib/ia)
[![Appel vocal](https://img.shields.io/badge/nouveau-appel%20par%20la%20voix-0D9488)](flutter_app/lib/voice)
[![Statut](https://img.shields.io/badge/usage-académique%20%2F%20démonstration-lightgrey)](#-licence--crédits)

<p align="center">
  <img src="docs/screenshots/login.png" width="210" alt="Écran de connexion"/>
  &nbsp;&nbsp;
  <img src="docs/screenshots/prof-appel-vocal.png" width="210" alt="Appel par la voix avec suggestion"/>
  &nbsp;&nbsp;
  <img src="docs/screenshots/prof-appel-ia.png" width="210" alt="Résultat de l'appel par reconnaissance faciale"/>
</p>

<p align="center">
  <i>Connexion · Appel par la voix (dictée + confirmation) · Appel par vidéo IA (résultat corrigeable)</i>
</p>

</div>

---

## 📑 Sommaire

- [✨ Aperçu](#-aperçu)
- [🎙️ Appel par la voix — la nouveauté](#️-appel-par-la-voix--la-nouveauté)
- [🤖 Appel par reconnaissance faciale vidéo](#-appel-par-reconnaissance-faciale-vidéo)
- [📱 Captures d'écran](#-captures-décran)
- [🧭 Architecture](#-architecture)
- [🛠️ Stack technique](#️-stack-technique)
- [🚀 Installation et configuration Firebase](#-installation-et-configuration-firebase)
- [🧪 Tests & qualité](#-tests--qualité)
- [🔒 Sécurité et vie privée](#-sécurité-et-vie-privée)
- [⚠️ Limites et pistes d'évolution](#️-limites-et-pistes-dévolution)
- [📄 Licence et crédits](#-licence-et-crédits)

---

## ✨ Aperçu

Application Android Flutter de **gestion des absences** pour un établissement, avec trois espaces :

| Espace | Ce qu'il permet de faire |
|---|---|
| 🛡️ **Administrateur** | Gérer les comptes (recherche, filtres, création, import CSV), les groupes, les matières et les séances (répétition hebdomadaire) ; enregistrer les visages des étudiants ; consulter les statistiques et les justificatifs |
| 👨‍🏫 **Professeur** | Voir les séances du jour, faire l'appel **manuellement**, **par la voix** ou **par vidéo avec IA**, corriger le résultat avant validation, consulter l'historique et répondre aux réclamations |
| 🎒 **Étudiant** | Consulter ses absences (total, par matière, détail), déposer une réclamation avec justificatif photo, suivre les réponses du professeur, recevoir une alerte au-delà de 5 absences non justifiées |

**Trois façons de faire l'appel, une seule règle : le professeur garde toujours le dernier mot.**

| Mode | Principe | Où ça s'exécute |
|---|---|---|
| ✍️ **Manuel** | Le professeur coche les absents dans la liste du groupe | Application |
| 🎙️ **Vocal** | Le professeur dicte « absent Yacine Amrani » ; l'application propose l'étudiant et demande confirmation | ASR du téléphone + appariement local |
| 🎥 **Vidéo IA** | Une vidéo de ~10 s est analysée pour reconnaître les visages du groupe ; le professeur corrige puis valide | 100 % sur le téléphone (ML Kit + TFLite) |

L'interface utilise **Material 3** avec un thème clair et un thème sombre automatique (indigo `#4F46E5`, teal `#0D9488`, ambre `#D97706`).

> ⚠️ **Configuration Firebase requise.** Ce dépôt ne contient volontairement **aucun** `google-services.json`, aucune clé de compte de service, aucun keystore et aucun mot de passe. Créez votre propre projet Firebase et placez votre fichier `google-services.json` localement (voir [Installation](#-installation-et-configuration-firebase)).

---

## 🎙️ Appel par la voix — la nouveauté

L'appel vocal a été ajouté pour rendre la prise de présence **plus rapide et plus naturelle** : au lieu de chercher un étudiant dans la liste, le professeur parle. La fonctionnalité utilise l'IA **à deux niveaux**, tout en gardant une validation humaine obligatoire.

### Le parcours complet

```mermaid
flowchart LR
    A["🎙️ Le professeur dicte<br/>« absent Yacine Amrani »"] --> B["Reconnaissance vocale<br/>(ASR du téléphone)"]
    B --> C["Normalisation du texte<br/>minuscules · accents · ponctuation"]
    C --> D["Appariement flou<br/>Levenshtein + mots-clés"]
    D --> E{"Carte de suggestion<br/>étudiant + score"}
    E -->|"✅ Confirmer"| F["Étudiant marqué<br/>absent / présent"]
    E -->|"✏️ Corriger"| G["Choisir un autre<br/>étudiant du groupe"]
    E -->|"🗑️ Ignorer"| H["Retour à l'écoute"]
    G --> F
    F --> I[("Firestore<br/>mode VOCAL")]
```

### Les 3 couches d'IA

| Couche | Rôle | Technologie | État |
|---|---|---|---|
| **1. Reconnaissance vocale (ASR)** | Transformer la parole en texte | `speech_to_text` 7.5.0, locale `fr_FR`, phrases contextuelles avec les noms des étudiants du groupe | ✅ Implémenté |
| **2. Compréhension locale** | Détecter « absent / présent », retrouver l'étudiant malgré les erreurs de transcription | Normalisation (accents, casse, ponctuation) + distance de Levenshtein + score par prénom/nom | ✅ Implémenté, hors ligne |
| **3. Compréhension en langage naturel** | Comprendre des phrases complexes (plusieurs noms, formulations variées) | LLM Gemini via Cloud Function, clé API côté serveur | 🔜 Piste d'évolution — non implémenté |

### Comment l'appariement fonctionne

1. **Normalisation** : « Absent Yacine Amrani » → `absent yacine amrani` (minuscules, sans accents ni ponctuation).
2. **Détection du statut** : les mots `absent`, `absente`, `absence`, `pas là`, `pas présent` indiquent une absence ; `présent`, `présente` indiquent une présence. Sans mot de statut, la présence est proposée par défaut.
3. **Nettoyage** : les mots de remplissage (`est`, `le`, `marque`, `aujourd'hui`, `svp`…) sont ignorés pour ne garder que les noms.
4. **Score de similarité** (0 à 1) : nom complet exact = `1.0` ; prénom ou nom seul reconnu exactement = `0.92` ; sinon similarité de Levenshtein sur le nom complet, le nom inversé et chaque partie du nom.
5. **Décision** : un étudiant est proposé dès **0,60**, considéré comme fiable à partir de **0,75**. Si le 2ᵉ candidat est à moins de **0,10** du 1ᵉʳ, le match est jugé **ambigu** et l'interface demande une confirmation explicite.
6. **Secours** : si certains téléphones Android renvoient uniquement un résultat partiel sans résultat final, le texte partiel est analysé dès l'arrêt de l'écoute.

### Garde-fous et traçabilité

- **Confirmation obligatoire** : la suggestion n'est jamais appliquée automatiquement. Le professeur peut *Confirmer*, *Choisir un autre étudiant* (liste complète du groupe) ou *Ignorer*.
- **Historique annulable** : chaque action vocale apparaît dans un historique avec un bouton *Annuler* qui restaure l'état précédent.
- **Mode de saisie tracé** : une absence créée par la voix est enregistrée avec `mode = VOCAL` dans Firestore.
- **Vie privée** : l'audio est traité par le service de reconnaissance vocale du téléphone ; l'application n'enregistre ni ne stocke aucun fichier audio. Seul le texte reconnu est analysé localement.
- **Robustesse** : variantes de noms, accents, erreurs de transcription (« Yacine » au lieu de « Yassine ») et réponses asynchrones du micro sont couvertes par les tests.

> 💡 Pourquoi un LLM plus tard ? L'ASR + l'appariement flou couvrent déjà les commandes simples et fonctionnent sans connexion. Un LLM via Cloud Function permettrait de comprendre des phrases comme « marque absents Yassine, Omar et Sara sauf Mehdi », sans jamais exposer la clé API dans l'APK. Cette couche est **volontairement laissée de côté** dans ce MVP.

---

## 🤖 Appel par reconnaissance faciale vidéo

Le flux historique de reconnaissance faciale (exigence **P-03**) est conservé : l'IA embarquée analyse une courte vidéo et propose la liste des présents/absents, que le professeur corrige avant validation.

```mermaid
flowchart LR
    V["🎥 Vidéo ~10 s<br/>(3 images/seconde)"] --> D["ML Kit<br/>détection des visages"]
    D --> A["Alignement des yeux<br/>gabarit ArcFace 112×112"]
    A --> E["MobileFaceNet (TFLite)<br/>empreinte faciale"]
    E --> C["Similarité cosinus<br/>avec les empreintes du groupe"]
    C --> S{"≥ 3 images<br/>score ≥ 0,55<br/>marge ≥ 0,05"}
    S --> R["Proposition d'appel<br/>présents · absents · inconnus"]
    R --> P["✏️ Correction du professeur<br/>puis validation"]
```

### Enregistrement et appel

1. **Enregistrer le visage** : Admin → Comptes → compte étudiant → *Enregistrer le visage*.
   Ajoutez **3 à 5 photos de face**, avec les **deux yeux visibles**, un bon éclairage et un visage occupant au moins **20 % de la largeur**.
2. **Faire l'appel** : Professeur → Séance → *Appel par vidéo (IA)*. Filmez environ **10 secondes**, visages de face, pas trop petits, lumière uniforme.
3. **Résultat** : les étudiants reconnus sont pré-cochés présents ; les visages non reconnus sont affichés pour être associés manuellement. Le professeur **corrige toujours avant de valider**.

### Paramètres de l'IA

| Paramètre | Valeur | Fichier |
|---|---|---|
| Seuil de similarité | `0,55` | `flutter_app/lib/ia/parametres_ia.dart` |
| Marge minimale sur le 2ᵉ candidat | `0,05` | `flutter_app/lib/ia/parametres_ia.dart` |
| Présence minimale | `3` images | `flutter_app/lib/ia/parametres_ia.dart` |
| Largeur maximale des images analysées | `1600` px | `flutter_app/lib/ia/parametres_ia.dart` |
| Version des empreintes | `v2` (avec alignement des yeux) | `flutter_app/lib/ia/face_embedder.dart` |

> 🔁 **Après la mise à jour de l'IA**, les empreintes **v1** (sans alignement des yeux) sont ignorées : le compte affiche **« visage à ré-enregistrer »**. Ré-enregistrez le visage concerné, sinon l'IA le marquera absent (correction manuelle possible).

### Pourquoi un étudiant présent peut être marqué absent

- Empreinte ancienne (v1) ou visage non enregistré → l'étudiant ne peut pas être reconnu.
- Visage trop petit, flou, de profil, masqué, en contre-jour ou mal éclairé.
- Photos d'enregistrement de mauvaise qualité (profil, yeux cachés, photo sombre, visage trop petit).
- Vidéo trop courte ou visage visible dans moins de 3 images.
- Groupe de la séance différent du groupe de l'étudiant.

En build debug, chaque image analysée écrit une ligne `[IA]` dans logcat :

```bash
adb logcat | grep '\[IA\]'
# [IA] frame 12: 4 visage(s) 3f2a91c8=0.78✓, ...
```

La vidéo n'est **jamais envoyée** à Firebase : elle est analysée localement puis supprimée du cache. Seuls les vecteurs faciaux (embeddings) sont stockés, dans la sous-collection privée `users/{id}/prive/visage`.

---

## 📱 Captures d'écran

> Captures de l'application avec un jeu de données de démonstration fictif.

### 👨‍🏫 Espace professeur — appel vocal et vidéo IA

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/prof-appel-vocal.png" width="200" alt="Appel par la voix"/></td>
    <td align="center"><img src="docs/screenshots/prof-appel.png" width="200" alt="Appel manuel"/></td>
    <td align="center"><img src="docs/screenshots/prof-appel-ia.png" width="200" alt="Résultat IA à corriger"/></td>
    <td align="center"><img src="docs/screenshots/prof-appel-video.png" width="200" alt="Appel par vidéo"/></td>
  </tr>
  <tr>
    <td align="center"><b>Appel par la voix</b><br/><sub>Dictée + suggestion à confirmer</sub></td>
    <td align="center"><b>Appel manuel</b><br/><sub>Liste du groupe, présents/absents</sub></td>
    <td align="center"><b>Résultat IA</b><br/><sub>Présents reconnus, absents à vérifier</sub></td>
    <td align="center"><b>Appel par vidéo</b><br/><sub>Capture et analyse locales</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/prof-seances.png" width="200" alt="Séances du jour"/></td>
    <td align="center"><img src="docs/screenshots/prof-historique.png" width="200" alt="Historique"/></td>
    <td align="center"><img src="docs/screenshots/prof-reclamations.png" width="200" alt="Réclamations"/></td>
    <td align="center"><img src="docs/screenshots/login-sombre.png" width="200" alt="Thème sombre"/></td>
  </tr>
  <tr>
    <td align="center"><b>Séances du jour</b><br/><sub>Matière, groupe, créneau</sub></td>
    <td align="center"><b>Historique</b><br/><sub>Absences par séance</sub></td>
    <td align="center"><b>Réclamations</b><br/><sub>Accepter ou refuser</sub></td>
    <td align="center"><b>Thème sombre</b><br/><sub>Material 3 automatique</sub></td>
  </tr>
</table>

### 🛡️ Espace administrateur

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/admin-comptes.png" width="200" alt="Gestion des comptes"/></td>
    <td align="center"><img src="docs/screenshots/admin-groupes.png" width="200" alt="Groupes"/></td>
    <td align="center"><img src="docs/screenshots/admin-matieres.png" width="200" alt="Matières"/></td>
    <td align="center"><img src="docs/screenshots/admin-seances.png" width="200" alt="Séances"/></td>
  </tr>
  <tr>
    <td align="center"><b>Comptes</b><br/><sub>Recherche, filtres, création</sub></td>
    <td align="center"><b>Groupes</b><br/><sub>Filière et niveau</sub></td>
    <td align="center"><b>Matières</b><br/><sub>Affectation prof / groupes</sub></td>
    <td align="center"><b>Séances</b><br/><sub>Planification et répétition</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/admin-statistiques.png" width="200" alt="Statistiques"/></td>
    <td align="center"><img src="docs/screenshots/admin-comptes-sombre.png" width="200" alt="Comptes en thème sombre"/></td>
    <td align="center"><img src="docs/screenshots/login.png" width="200" alt="Connexion"/></td>
  </tr>
  <tr>
    <td align="center"><b>Statistiques</b><br/><sub>Taux d'absence et réclamations</sub></td>
    <td align="center"><b>Comptes (sombre)</b><br/><sub>Confort visuel</sub></td>
    <td align="center"><b>Connexion</b><br/><sub>Email / mot de passe</sub></td>
  </tr>
</table>

### 🎒 Espace étudiant

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/etudiant-absences.png" width="230" alt="Mes absences"/></td>
    <td align="center"><img src="docs/screenshots/etudiant-reclamations.png" width="230" alt="Mes réclamations"/></td>
    <td align="center"><img src="docs/screenshots/etudiant-nouvelle-reclamation.png" width="230" alt="Nouvelle réclamation"/></td>
  </tr>
  <tr>
    <td align="center"><b>Mes absences</b><br/><sub>Total, par matière, détail et alerte de seuil</sub></td>
    <td align="center"><b>Mes réclamations</b><br/><sub>Suivi du statut et des réponses</sub></td>
    <td align="center"><b>Nouvelle réclamation</b><br/><sub>Message + justificatif photo</sub></td>
  </tr>
</table>

---

## 🧭 Architecture

### Vue d'ensemble

```mermaid
flowchart TB
    subgraph UI["🖥️ Flutter — Material 3 (lib/ui)"]
        direction LR
        AUTH["Auth<br/>Connexion"]
        ADM["Admin<br/>Comptes · Groupes · Matières<br/>Séances · Visages · Stats"]
        PROF["Professeur<br/>Séances · Appel manuel<br/>Appel vocal · Appel vidéo<br/>Historique · Réclamations"]
        ETU["Étudiant<br/>Absences · Réclamations"]
    end

    subgraph IA["🧠 IA embarquée (lib/ia)"]
        ML["ML Kit Face Detection"]
        ALIGN["Alignement des yeux<br/>ArcFace 112×112"]
        TFL["MobileFaceNet TFLite<br/>embeddings v2"]
        MATCH["Similarité cosinus"]
    end

    subgraph VOICE["🎙️ Appel vocal (lib/voice)"]
        ASR["SpeechService<br/>speech_to_text (ASR)"]
        NORM["TextNormalizer"]
        VM["VoiceMatcher<br/>Levenshtein flou"]
    end

    subgraph DATA["🗂️ Données (lib/data, lib/models)"]
        STATE["AppState / Provider"]
        REPO["Repositories"]
    end

    subgraph FB["☁️ Firebase (firebase/)"]
        FA["Authentication"]
        FS["Cloud Firestore<br/>+ règles de sécurité"]
        ST["Storage"]
        FCM["Cloud Messaging"]
        CF["Cloud Functions<br/>europe-west1"]
    end

    UI --> STATE --> REPO
    PROF --> IA
    PROF --> VOICE
    ADM --> IA
    REPO --> FA
    REPO --> FS
    REPO --> ST
    REPO --> FCM
    FS --> CF
    CF --> FCM
```

### Flux d'une absence

```mermaid
sequenceDiagram
    autonumber
    participant P as 👨‍🏫 Professeur
    participant APP as 📱 Application
    participant FS as 🔥 Firestore
    participant CF as ⚡ Cloud Function
    participant E as 🎒 Étudiant

    P->>APP: Valide l'appel (manuel, vocal ou vidéo)
    APP->>FS: Crée les absences (mode MANUEL / VOCAL / IA)
    FS-->>CF: Déclencheur onDocumentCreated
    CF->>E: Notification FCM « Absence enregistrée »
    CF->>CF: Compte les absences non justifiées
    alt ≥ 5 absences non justifiées
        CF->>E: Notification « Seuil d'absences atteint »
    end
    E->>APP: Dépose une réclamation + justificatif
    APP->>FS: Crée la réclamation
    FS-->>CF: Notifie le professeur
    P->>APP: Accepte / refuse la réclamation
    APP->>FS: Met à jour la réclamation et l'absence
    FS-->>CF: Notifie l'étudiant
```

### Structure du dépôt

```text
.
├── flutter_app/                    # Application Android Flutter (IA incluse)
│   ├── lib/
│   │   ├── data/                   # Repositories Firebase + AppState (Provider)
│   │   ├── ia/                     # ML Kit, alignement des yeux, TFLite, matching, analyse vidéo
│   │   ├── models/                 # Modèles Firestore + ResultatAppel
│   │   ├── services/               # Notifications FCM
│   │   ├── ui/
│   │   │   ├── theme.dart          # Thème Material 3 clair/sombre
│   │   │   ├── common.dart         # Composants partagés (cartes, chips, en-têtes)
│   │   │   ├── auth/               # Connexion, changement de mot de passe
│   │   │   ├── admin/              # Comptes, groupes, matières, séances, visages, stats
│   │   │   ├── prof/               # Séances, appel manuel/vocal/vidéo, historique, réclamations
│   │   │   └── etudiant/           # Absences, réclamations
│   │   └── voice/                  # ASR, normalisation, appariement flou (appel vocal)
│   ├── assets/
│   │   ├── mobilefacenet.tflite    # Modèle embarqué
│   │   ├── MODEL_LICENSE.txt       # Source, SHA-256 et licence du modèle
│   │   └── LISEZ-MOI.txt
│   ├── test/
│   │   ├── ia/                     # Tests alignement + matching
│   │   ├── ui/                     # Tests de layout (360×800, 320×640, clair/sombre)
│   │   ├── voice/                  # Tests normalisation + appariement vocal
│   │   └── widget_test.dart
│   ├── android/
│   ├── third_party/                # Correctifs locaux camera_android_camerax / video_thumbnail
│   ├── build_install.sh            # Build APK debug + installation USB
│   ├── install.sh
│   └── README.md                   # Guide technique de l'application
├── firebase/
│   ├── firestore.rules             # Règles de sécurité Firestore
│   ├── firestore.indexes.json      # Index composites
│   ├── storage.rules               # Règles Storage
│   ├── functions/                  # Notifications FCM + suppression de compte
│   └── scripts/                    # Script de création des comptes/données de test
├── docs/screenshots/               # Captures d'écran pour la documentation
└── README.md
```

---

## 🛠️ Stack technique

| Domaine | Technologies |
|---|---|
| **Application** | Flutter 3.x, Dart 3.9+, Material 3, `provider`, `intl`, `uuid` |
| **Reconnaissance faciale** | `google_mlkit_face_detection`, `tflite_flutter`, `image`, `video_thumbnail`, `camera`, `image_picker` |
| **Appel vocal** | `speech_to_text` 7.5.0, normalisation et appariement Levenshtein maison (aucun appel réseau) |
| **Backend** | Firebase Auth (email/mot de passe), Cloud Firestore, Storage, Cloud Messaging, Cloud Functions Node.js 20 (`europe-west1`) |
| **Ressources** | `permission_handler`, `flutter_local_notifications` |
| **Cible** | Android 8.0+ (`minSdk 26`), package `com.gestion.absences` |

---

## 🚀 Installation et configuration Firebase

### 1. Prérequis

- [Flutter SDK](https://docs.flutter.dev/get-started/install) 3.x (Dart 3.9+)
- Android SDK + un téléphone Android 8.0+ (ou un émulateur)
- Un projet Firebase (forfait **Blaze** requis pour les Cloud Functions — le quota gratuit suffit en général)

### 2. Créer le projet Firebase

1. Créez un projet sur <https://console.firebase.google.com>.
2. Ajoutez une **application Android** avec le package **`com.gestion.absences`**.
3. Téléchargez **`google-services.json`** et placez-le dans :

```text
flutter_app/android/app/google-services.json
```

> 🔐 Ce fichier est ignoré par Git. Ne le commitez jamais.

4. Dans la console Firebase, activez :
   - **Authentication** → méthode **E-mail/Mot de passe** ;
   - **Cloud Firestore** (mode production, région `europe-west1` de préférence) ;
   - **Storage** ;
   - **Cloud Messaging** (automatique pour Android).

### 3. Déployer les règles et les fonctions

```bash
cd firebase
firebase login
firebase use --add          # sélectionnez votre projet
cd functions && npm install && cd ..
firebase deploy --only firestore,storage,functions
```

### 4. Créer les comptes et données de test

L'application ne permet pas de s'inscrire soi-même. Le script crée un administrateur, deux professeurs, six étudiants, deux groupes, trois matières et des séances de démonstration.

1. Console Firebase → **Paramètres du projet** → **Comptes de service** → *Générer une nouvelle clé privée*.
2. Enregistrez le fichier sous **`firebase/scripts/service-account.json`** (ignoré par Git — ne le partagez jamais).
3. Lancez le script en choisissant vous-même le mot de passe de test (il n'est pas stocké dans le dépôt) :

```bash
cd firebase/scripts
npm install
MOT_DE_PASSE='un-mot-de-passe-de-test' node creer-donnees-test.js
```

Comptes créés :

| Rôle | Email |
|---|---|
| Administrateur | `admin@ecole.ma` |
| Professeur (Java, Maths) | `prof.java@ecole.ma` |
| Professeur (Réseaux) | `prof.reseaux@ecole.ma` |
| Étudiants GI-2A | `etudiant1@ecole.ma` … `etudiant4@ecole.ma` |
| Étudiants GI-2B | `etudiant5@ecole.ma`, `etudiant6@ecole.ma` |

> Les comptes ci-dessus sont uniquement destinés aux tests. Le mot de passe est celui que vous avez passé dans `MOT_DE_PASSE`.

### 5. Lancer l'application

```bash
cd flutter_app
flutter pub get
flutter run
```

Le fichier `google-services.json` doit être présent dans `flutter_app/android/app/`, sinon la compilation Android échoue.

### 6. Construire et installer l'APK par USB

Activez le **débogage USB** sur le téléphone, branchez-le, puis :

```bash
cd flutter_app
./build_install.sh
```

Ou manuellement :

```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n com.gestion.absences/com.gestion.absences.gestion_absences.MainActivity
```

L'APK est généré dans `flutter_app/build/app/outputs/flutter-apk/app-debug.apk`.

> 📲 Sur certains téléphones (MIUI/Xiaomi notamment), Android affiche une confirmation **« Installer via USB »** à l'écran : acceptez-la (et cochez *Se souvenir de mon choix*), sinon `adb install` échoue avec `INSTALL_FAILED_USER_RESTRICTED`.

---

## 🧪 Tests & qualité

```bash
cd flutter_app
flutter analyze lib test   # 0 erreur / avertissement
flutter test               # 29 tests
```

| Suite | Ce qui est vérifié |
|---|---|
| `test/voice/text_normalizer_test.dart` | Accents, ponctuation, détection absence/présence, mots ignorés |
| `test/voice/voice_matcher_test.dart` | Score exact, fautes de frappe (« Yacine » → « Yassine »), ambiguïté, prénom/nom seul, homonymes |
| `test/ia/face_aligner_test.dart` | Alignement des yeux sur le gabarit 112×112 |
| `test/ia/face_matcher_test.dart` | Similarité cosinus, seuil et marge de décision |
| `test/ui/layout_smoke_test.dart` | Rendu sans débordement sur 360×800 et 320×640, en clair et en sombre (connexion, appel vocal, appel vidéo, mot de passe) |
| `test/widget_test.dart` | Tests de widgets de base |

---

## 🔒 Sécurité et vie privée

- **Règles Firestore et Storage** dans `firebase/` : chaque rôle n'accède qu'à ses propres données ; seul le professeur de la séance crée les absences ; seul l'administrateur gère les comptes, groupes, matières et séances.
- **Empreintes faciales isolées** : stockées dans `users/{id}/prive/visage`, non lisibles par les étudiants (même leur propre empreinte). Les photos d'enregistrement sont supprimées après calcul de l'embedding.
- **Vidéo d'appel locale** : jamais envoyée à Firebase, analysée sur le téléphone puis supprimée du cache.
- **Audio non stocké** : l'appel vocal n'enregistre aucun fichier son ; seul le texte reconnu est utilisé localement.
- **Aucun secret dans le dépôt** : `.gitignore` exclut `google-services.json`, `firebase/scripts/service-account*.json`, `key.properties`, `*.keystore`, `*.jks`, dossiers de build et fichiers IDE.
- **Aucun mot de passe codé en dur** : le mot de passe des comptes de test est fourni via la variable d'environnement `MOT_DE_PASSE`.

---

## ⚠️ Limites et pistes d'évolution

- **Appel vocal** : la reconnaissance vocale dépend du service vocal du téléphone (souvent Google) ; le bruit de classe et les noms proches peuvent produire des ambiguïtés — d'où la carte de confirmation systématique. Le LLM (Gemini via Cloud Function) reste une piste, non implémentée dans ce MVP.
- **Reconnaissance faciale** : un visage non enregistré, trop petit, flou, masqué ou de profil ne peut pas être reconnu. Les seuils (`0,55` / `0,05` / `3` images) sont à ajuster avec de vraies vidéos de classe.
- **Validation terrain** : la validation de la reconnaissance faciale sur de vraies vidéos de classe reste à faire.
- **Données biométriques** : un déploiement réel exige le consentement des personnes, une base légale, une politique de conservation et une évaluation des erreurs et biais. Le modèle inclus est fourni pour un usage scolaire/démonstration.

---

## 📄 Licence et crédits

- **Modèle MobileFaceNet** : voir [`flutter_app/assets/MODEL_LICENSE.txt`](flutter_app/assets/MODEL_LICENSE.txt) (source, empreinte SHA-256 et licence BSD-3-Clause).
- **Code applicatif** : projet académique publié à titre de démonstration, sans licence open-source explicite.
- **Remerciements** : Flutter et Material Design, Firebase, Google ML Kit, MobileFaceNet, `speech_to_text`.

---

<div align="center">
  <sub>Fait avec ❤️ et Flutter — appel manuel, vocal et vidéo IA, au service des enseignants.</sub>
</div>
