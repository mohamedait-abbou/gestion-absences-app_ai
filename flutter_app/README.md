<div align="center">

# 📱 Gestion des Absences — application Flutter

**Application Android du projet Gestion des Absences : appel manuel, appel par la voix et appel par reconnaissance faciale vidéo (IA embarquée).**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.9%2B-0175C2?logo=dart&logoColor=white)](https://dart.dev)
[![Android](https://img.shields.io/badge/Android-8.0%2B-3DDC84?logo=android&logoColor=white)](https://www.android.com)
[![Tests](https://img.shields.io/badge/tests-29%20passing-brightgreen)](#-tests)
[![Doc](https://img.shields.io/badge/guide%20complet-README%20racine-4F46E5)](../README.md)

</div>

> 📖 **Guide complet** (fonctionnalités, captures d'écran, architecture, Firebase, sécurité) : [`../README.md`](../README.md).

---

## 🚀 Démarrage rapide

**Prérequis :** Flutter 3.x (Dart 3.9+), Android SDK, un téléphone Android 8.0+ ou un émulateur.

La configuration Firebase n'est **pas** incluse dans le dépôt. Suivez le guide racine, puis placez votre fichier ici :

```text
android/app/google-services.json
```

Puis :

```bash
flutter pub get
flutter analyze lib test
flutter test
flutter run
```

### Installer sur un téléphone USB

```bash
./build_install.sh
```

Ou manuellement :

```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n com.gestion.absences/com.gestion.absences.gestion_absences.MainActivity
```

> 📲 Sur MIUI/Xiaomi, Android demande de confirmer **« Installer via USB »** à l'écran (cochez *Se souvenir de mon choix*). Sans cette confirmation, `adb install` échoue avec `INSTALL_FAILED_USER_RESTRICTED`.

---

## 🗂️ Structure du code

```text
lib/
├── main.dart                       # Point d'entrée + thème Material 3
├── data/
│   ├── app_state.dart              # Session, Provider, notifs, résultat d'appel en attente
│   └── repositories.dart           # Repositories Firebase (Auth, Users, Référentiel, Séances, Absences, Réclamations, Visages)
├── ia/
│   ├── parametres_ia.dart          # Seuils et constantes de la reconnaissance faciale
│   ├── face_aligner.dart           # Alignement des yeux → gabarit ArcFace 112×112
│   ├── face_embedder.dart          # MobileFaceNet TFLite → embeddings v2
│   ├── face_matcher.dart           # Similarité cosinus + seuil + marge
│   ├── face_recognition_service.dart  # Détection ML Kit + pipeline d'analyse vidéo
│   └── ...
├── models/
│   ├── models.dart                 # AppUser, Groupe, Matiere, Seance, Absence, Reclamation, énums (ModeSaisie, Statut…)
│   └── resultat_appel.dart         # Contrat de résultat d'appel (présents, absents, inconnus)
├── services/
│   └── notification_service.dart   # FCM + notifications locales
├── ui/
│   ├── theme.dart                  # Thème Material 3 clair / sombre
│   ├── common.dart                 # Composants partagés (PastilleIcone, ChipStatut, CarteInfo, SectionTitre…)
│   ├── app.dart                    # Portail racine selon la session
│   ├── auth/                       # Connexion, changement de mot de passe
│   ├── admin/                      # Comptes, groupes, matières, séances, visages, statistiques
│   ├── prof/                       # Séances, appel manuel, appel vocal, appel vidéo IA, historique, réclamations
│   └── etudiant/                   # Absences, réclamations, nouvelle réclamation
└── voice/
    ├── speech_service.dart         # Encapsulation speech_to_text (ASR, erreurs, mots-clés)
    ├── text_normalizer.dart        # Normalisation accents/casse/ponctuation, détection absent/présent
    └── voice_matcher.dart          # Appariement flou des noms (Levenshtein) + scores de confiance
```

---

## 🎙️ Appel par la voix

Le professeur dicte un nom (par exemple « absent Yacine Amrani »). L'application affiche une **carte de suggestion** avec l'étudiant proposé et un score, puis le professeur **confirme**, **corrige** ou **ignore**. Rien n'est enregistré sans validation.

### Pipeline

1. **`SpeechService`** (`lib/voice/speech_service.dart`) initialise `speech_to_text` (locale `fr_FR`, résultats partiels, `listenFor: 20 s`, `pauseFor: 4 s`), transmet les **noms des étudiants du groupe** comme `contextualPhrases` et expose des messages d'erreur clairs (micro, réseau, permission, timeout…).
2. **`TextNormalizer`** met le texte en minuscules, retire accents et ponctuation, détecte si la phrase exprime une **absence** (`absent`, `absente`, `absence`, `pas là`, `pas présent`…) ou une **présence** (`présent`, `présente`…), et ignore les mots de remplissage (`est`, `le`, `marque`, `aujourd'hui`, `svp`…).
3. **`VoiceMatcher.analyser(texte, etudiants)`** calcule un score de similarité (0 à 1) pour chaque étudiant du groupe :
   - nom complet (ou inversé) exact → `1.0` ;
   - prénom ou nom seul reconnu exactement → `0.92` ;
   - sinon meilleur score entre similarité de Levenshtein sur le nom complet/inversé et moyenne des similarités par prénom/nom.
4. **Décision** :
   - suggestion dès **`seuilSuggestion = 0.60`** ;
   - fiable à partir de **`seuilConfiance = 0.75`** ;
   - **ambigu** si le 2ᵉ candidat dépasse `0.60` et que l'écart avec le 1ᵉʳ est inférieur à **`margeMin = 0.10`** → confirmation manuelle requise ;
   - les 4 meilleurs candidats sont conservés pour l'affichage.
5. **Filet de sécurité** : si un téléphone renvoie seulement un résultat partiel sans résultat final, le texte partiel est analysé à l'arrêt de l'écoute. Chaque action vocale entre dans un **historique annulable**. L'absence est enregistrée avec `ModeSaisie.vocal` (`VOCAL` dans Firestore).

> 🔜 **Évolution possible** : ajouter une couche LLM (Gemini via Cloud Function, clé API côté serveur) pour comprendre des phrases complexes avec plusieurs noms. Non implémentée dans ce MVP.

---

## 🤖 Reconnaissance faciale

### Enregistrement du visage

1. Admin → Comptes → compte étudiant → **Enregistrer le visage**.
2. Ajoutez **3 à 5 photos** de face, avec les **deux yeux visibles**, un bon éclairage et le visage occupant au moins **20 % de la largeur**.
3. L'application détecte les yeux, redresse le visage et le recadre sur un gabarit **ArcFace 112 × 112** avant de calculer l'empreinte. C'est cet alignement qui rend la comparaison fiable.
4. Seuls les **vecteurs** sont stockés dans `users/{id}/prive/visage` ; les photos sont supprimées après l'analyse.

### Appel par vidéo

1. Professeur → Séance → **Appel par vidéo (IA)**.
2. Filmez environ **10 secondes**, visages de face, pas trop petits, lumière uniforme.
3. L'analyse extrait **3 images/seconde**, détecte et aligne les visages, puis compare chaque visage aux empreintes du groupe.
4. Un étudiant est présent s'il est reconnu dans au moins **3 images**, avec un score cosinus ≥ **0,55** et une marge ≥ **0,05** sur le deuxième étudiant.
5. Le professeur **corrige le résultat avant validation**. Les visages non reconnus sont affichés pour être associés manuellement.

### Après une mise à jour de l'IA

Les empreintes de l'ancienne version (version 1, sans alignement) sont **ignorées**. Le compte apparaît alors avec la mention **« visage à ré-enregistrer »**. Ré-enregistrez les visages concernés : sans cela, l'IA les marquera absents (correction manuelle possible).

### Paramètres (`lib/ia/parametres_ia.dart`)

| Constante | Valeur | Rôle |
|---|---|---|
| `seuilSimilarite` | `0.55` | Score cosinus minimal pour retenir un étudiant |
| `margeSimilarite` | `0.05` | Écart minimal avec le 2ᵉ étudiant |
| `imagesMinPresence` | `3` | Nombre minimal d'images où l'étudiant doit être reconnu |
| `largeurMaxImage` | `1600` | Largeur maximale des images vidéo analysées |

### Diagnostic

En build debug, les logs `[IA]` affichent, pour chaque image, le nombre de visages, le meilleur étudiant, son score et si le match est retenu :

```bash
adb logcat | grep '\[IA\]'
```

---

## 🎨 Interface

- **Material 3** clair/sombre automatique (`ThemeMode.system`), défini dans `lib/ui/theme.dart` : indigo `#4F46E5`, teal `#0D9488`, ambre `#D97706`.
- Composants réutilisables dans `lib/ui/common.dart` : `PastilleIcone`, `ChipStatut`, `CarteInfo`, `SectionTitre`, `appBarAvecDeconnexion`, couleurs sémantiques `couleurSucces` / `couleurAlerte`.
- Écrans principaux :
  - **Auth** : connexion, changement de mot de passe ;
  - **Admin** : onglets Comptes (recherche, filtres, création via FAB), Groupes, Matières, Séances, Statistiques ; enregistrement des visages ;
  - **Professeur** : séances du jour, historique, réclamations, appel manuel, appel vocal, appel vidéo IA ;
  - **Étudiant** : absences (total, par matière, détail), réclamations, nouvelle réclamation avec justificatif photo.

---

## 🧪 Tests

```bash
flutter analyze lib test   # 0 erreur / avertissement (lints info uniquement)
flutter test               # 29 tests
```

| Fichier | Contenu |
|---|---|
| `test/voice/text_normalizer_test.dart` | Normalisation, accents, statut absent/présent |
| `test/voice/voice_matcher_test.dart` | Appariement exact, fautes de frappe, ambiguïté, prénom/nom seul |
| `test/ia/face_aligner_test.dart` | Alignement des yeux |
| `test/ia/face_matcher_test.dart` | Similarité cosinus, seuils et marges |
| `test/ui/layout_smoke_test.dart` | Rendu sans débordement sur 360×800 et 320×640, thèmes clair/sombre (connexion, appel vocal, appel vidéo, mot de passe) |
| `test/widget_test.dart` | Tests de widgets de base |

---

## ⚠️ Limites connues

- La reconnaissance vocale dépend du service vocal du téléphone ; le bruit et les prénoms proches peuvent créer des ambiguïtés — la confirmation par le professeur est **obligatoire**.
- Un visage non enregistré, trop petit, flou, masqué, de profil ou en contre-jour est difficile à reconnaître.
- L'IA est une **aide à l'appel**, pas une décision automatique : le professeur doit toujours vérifier et corriger.
- La reconnaissance faciale réelle exige le consentement des personnes, une base légale et une politique de conservation. Le modèle inclus est prévu pour un usage scolaire/démonstration (voir `assets/MODEL_LICENSE.txt`).
- La validation de la reconnaissance faciale sur de vraies vidéos de classe reste à faire.
