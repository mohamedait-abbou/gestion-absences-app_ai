# Gestion des absences — application Flutter

Application Android Flutter avec appel manuel ou reconnaissance faciale hors ligne.

La configuration Firebase n'est **pas** incluse. Suivez le guide principal dans le [`README.md`](../README.md), puis placez votre fichier ici :

```text
android/app/google-services.json
```

## Lancer

```bash
flutter pub get
flutter run
```

## Installer sur un téléphone USB

```bash
./build_install.sh
```

Ou manuellement :

```bash
flutter build apk --debug
adb install -r build/app/outputs/flutter-apk/app-debug.apk
adb shell am start -n com.gestion.absences/com.gestion.absences.gestion_absences.MainActivity
```

## Structure

- `lib/data/` : repositories Firebase + état de session
- `lib/ia/` : détection ML Kit, alignement des yeux, MobileFaceNet/TFLite, similarité cosinus, analyse vidéo
- `lib/models/` : modèles Firestore + contrat `ResultatAppel`
- `lib/ui/` : écrans Auth / Admin / Prof / Étudiant
- `lib/services/` : notifications FCM
- `assets/mobilefacenet.tflite` : modèle inclus, voir `assets/MODEL_LICENSE.txt`

## Reconnaissance faciale

### Enregistrement

1. Admin → Comptes → compte étudiant → **Enregistrer le visage**.
2. Ajoutez **3 à 5 photos** de face, avec les **deux yeux visibles**, un bon éclairage et le visage occupant au moins **20 % de la largeur**.
3. L'application détecte les yeux, redresse le visage et le recadre sur un gabarit **ArcFace 112 × 112** avant de calculer l'empreinte. C'est cet alignement qui rend la comparaison fiable.
4. Seuls les vecteurs sont stockés dans `users/{id}/prive/visage` ; les photos sont supprimées du cache après l'analyse.

### Appel par vidéo

1. Professeur → Séance → **Appel par vidéo (IA)**.
2. Filmez environ 10 secondes, visages de face, pas trop petits, lumière uniforme.
3. L'analyse extrait 3 images/seconde, détecte et aligne les visages, puis compare chaque visage aux empreintes du groupe.
4. Un étudiant est présent s'il est reconnu dans au moins **3 images**, avec un score cosinus ≥ **0,55** et une marge ≥ **0,05** sur le deuxième étudiant.
5. Le professeur corrige le résultat avant validation. Les visages non reconnus sont affichés pour être associés manuellement.

### Après une mise à jour

Les empreintes de l'ancienne version (version 1, sans alignement) sont **ignorées**. Le compte apparaît alors avec la mention **« visage à ré-enregistrer »**. Ré-enregistrez les visages concernés : sans cela, l'IA les marquera absents (correction manuelle possible).

### Réglages

Les paramètres sont dans `lib/ia/parametres_ia.dart` :

- `seuilSimilarite` : seuil de reconnaissance (0,55 par défaut) ;
- `margeSimilarite` : écart minimal avec le deuxième étudiant (0,05) ;
- `imagesMinPresence` : nombre minimal d'images où l'étudiant doit être reconnu (3) ;
- `largeurMaxImage` : largeur maximale des images vidéo analysées (1600 px).

### Diagnostic

En build debug, les logs `[IA]` affichent, pour chaque image, le nombre de visages, le meilleur étudiant, son score et si le match est retenu. Utilisez `adb logcat | grep '\[IA\]'` pour vérifier les scores réels.

## Limites

- Un visage non enregistré ne peut pas être reconnu.
- Les visages trop petits, flous, masqués, de profil ou en contre-jour sont difficiles à reconnaître.
- L'IA est une aide à l'appel, pas une décision automatique : le professeur doit toujours vérifier et corriger.
- La reconnaissance faciale réelle exige le consentement des personnes, une base légale et une politique de conservation. Le modèle inclus est prévu pour un usage scolaire/démonstration.
