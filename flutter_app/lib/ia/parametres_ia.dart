/// Paramètres du module de reconnaissance faciale (section 6 du cahier des charges).
/// Valeurs à régler pendant les tests en classe.
class ParametresIA {
  static const String fichierModele = 'assets/mobilefacenet.tflite';

  static const int dureeVideoSecondes = 10;
  static const int imagesParSeconde = 3;

  /// Version du format d'embedding. La version 2 utilise l'alignement des yeux
  /// (gabarit ArcFace). Les anciens vecteurs, calculés sur un simple recadrage
  /// rectangulaire, ne sont pas fiables et doivent être ré-enregistrés.
  static const int versionVisage = 2;

  /// Seuil de similarité cosinus (0..1). Plus haut = moins de faux positifs.
  /// Avec des visages alignés, deux photos du même étudiant dépassent
  /// généralement 0,70 ; deux étudiants différents restent proches de 0.
  static const double seuilSimilarite = 0.55;

  /// Marge minimale entre le meilleur étudiant et le deuxième meilleur pour
  /// accepter une reconnaissance. Évite les faux positifs entre visages
  /// ressemblants.
  static const double margeSimilarite = 0.05;

  /// Un étudiant est présent s'il est reconnu dans au moins ce nombre d'images.
  static const int imagesMinPresence = 3;

  /// Deux visages inconnus plus similaires que ce seuil = même personne.
  static const double seuilRegroupementInconnus = 0.55;
  static const int imagesMinInconnu = 2;

  /// Taille minimale d'un visage (proportion de la largeur image).
  static const double tailleMinVisage = 0.04;

  /// Pour l'enregistrement, le visage doit être plus grand : un petit visage
  /// donne un embedding peu fiable même après alignement.
  static const double tailleMinVisageEnregistrement = 0.20;

  /// Angles maximaux acceptés à l'enregistrement (degrés).
  static const double angleMaxYaw = 25;
  static const double angleMaxRoll = 20;
  static const double angleMaxPitch = 25;

  /// Les images vidéo sont réduites à cette largeur max avant analyse.
  /// 1600 px conserve mieux les petits visages qu'une réduction à 1280 px.
  static const int largeurMaxImage = 1600;

  /// Côté maximum des photos d'enregistrement avant analyse ML Kit.
  /// Une photo 50 MP ferait allouer ~75 Mo de buffer NV21 à ML Kit et
  /// déclencherait un OutOfMemoryError sur Android.
  static const int dimensionMaxPhoto = 1600;

  static const int photosMin = 3;
  static const int photosMax = 5;
}
