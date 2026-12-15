import 'dart:math';
import 'package:image/image.dart' as img;
import 'package:tflite_flutter/tflite_flutter.dart';
import 'parametres_ia.dart';

/// Transforme un visage recadré en embedding avec MobileFaceNet (TFLite).
/// La taille d'entrée et la dimension de sortie sont lues depuis le modèle.
class FaceEmbedder {
  Interpreter? _interpreter;
  int lot = 1;
  int tailleEntree = 112;
  int dimension = 192;
  bool get estPret => _interpreter != null;

  Future<void> charger() async {
    try {
      _interpreter = await Interpreter.fromAsset(
        ParametresIA.fichierModele.replaceFirst('assets/', ''),
      );
    } catch (e) {
      // tenter avec le chemin complet asset
      try {
        _interpreter = await Interpreter.fromAsset(ParametresIA.fichierModele);
      } catch (_) {
        rethrow;
      }
    }
    final input = _interpreter!.getInputTensor(0);
    final output = _interpreter!.getOutputTensor(0);
    final inShape = input.shape; // [1,112,112,3] ou [2,...]
    final outShape = output.shape; // [1,D]
    lot = inShape[0] < 1 ? 1 : inShape[0];
    tailleEntree = inShape[1];
    dimension = outShape.last;
  }

  /// Embedding normalisé (norme 1).
  List<double> embedding(img.Image visage) {
    final interp = _interpreter;
    if (interp == null) {
      throw StateError('Modèle non chargé (${ParametresIA.fichierModele}).');
    }
    final resized =
        (visage.width == tailleEntree && visage.height == tailleEntree)
        ? visage
        : img.copyResize(
            visage,
            width: tailleEntree,
            height: tailleEntree,
            interpolation: img.Interpolation.linear,
          );

    // input: [lot, h, w, 3]
    final input = List.generate(
      lot,
      (_) => List.generate(
        tailleEntree,
        (y) => List.generate(tailleEntree, (x) {
          final p = resized.getPixel(x, y);
          return [
            (p.r - 127.5) / 128.0,
            (p.g - 127.5) / 128.0,
            (p.b - 127.5) / 128.0,
          ];
        }),
      ),
    );

    // output: [lot, dimension]
    final output = List.generate(lot, (_) => List.filled(dimension, 0.0));
    interp.run(input, output);
    return _normaliser(
      List<double>.from(output[0].map((e) => (e as num).toDouble())),
    );
  }

  List<double> _normaliser(List<double> v) {
    var somme = 0.0;
    for (final x in v) {
      somme += x * x;
    }
    final norme = sqrt(somme);
    final d = norme > 0 ? norme : 1.0;
    return v.map((x) => x / d).toList(growable: false);
  }

  void fermer() {
    _interpreter?.close();
    _interpreter = null;
  }
}
