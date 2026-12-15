/// Paramètres du module de reconnaissance faciale (section 6 du cahier des charges).
/// Valeurs à régler pendant les tests en classe.
class ParametresIA {
  static const String fichierModele = 'assets/mobilefacenet.tflite';

  static const int dureeVideoSecondes = 10;
  static const int imagesParSeconde = 3;

  /// Seuil de similarité cosinus (0..1). Plus haut = moins de faux positifs.
  static const double seuilSimilarite = 0.60;

  /// Un étudiant est présent s'il est reconnu dans au moins ce nombre d'images.
  static const int imagesMinPresence = 2;

  /// Deux visages inconnus plus similaires que ce seuil = même personne.
  static const double seuilRegroupementInconnus = 0.55;
  static const int imagesMinInconnu = 2;

  /// Taille minimale d'un visage (proportion de la largeur image).
  static const double tailleMinVisage = 0.04;

  /// Les images vidéo sont réduites à cette largeur max avant analyse.
  static const int largeurMaxImage = 1280;

  /// Côté maximum des photos d'enregistrement avant analyse ML Kit.
  /// Une photo 50 MP ferait allouer ~75 Mo de buffer NV21 à ML Kit et
  /// déclencherait un OutOfMemoryError sur Android.
  static const int dimensionMaxPhoto = 1600;

  static const int photosMin = 3;
  static const int photosMax = 5;
}
