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

## Structure

- `lib/data/` : repositories Firebase + état de session
- `lib/ia/` : ML Kit, MobileFaceNet/TFLite, similarité cosinus, analyse vidéo
- `lib/models/` : modèles Firestore + contrat `ResultatAppel`
- `lib/ui/` : écrans Auth / Admin / Prof / Étudiant
- `lib/services/` : notifications FCM
- `assets/mobilefacenet.tflite` : modèle inclus, voir `assets/MODEL_LICENSE.txt`

## Reconnaissance faciale

- Enregistrez 3 à 5 photos par étudiant (Admin → Comptes → visage).
- Un étudiant sans visage enregistré ne peut pas être reconnu.
- Seuil de similarité et nombre minimal d'images : `lib/ia/parametres_ia.dart`.
- Le résultat de l'IA doit toujours être corrigé/validé par le professeur.
