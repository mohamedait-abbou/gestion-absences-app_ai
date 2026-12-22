import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Encapsule le moteur de reconnaissance vocale du téléphone.
///
/// La reconnaissance se fait avec le service vocal Android (souvent Google) :
/// l'audio ne passe pas par notre serveur. Seul le texte reconnu est utilisé.
class SpeechService {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _initialise = false;

  bool get disponible => _speech.isAvailable;
  bool get ecoute => _speech.isListening;

  Future<bool> initialiser({
    void Function(String)? onErreur,
    void Function(String)? onStatut,
  }) async {
    if (_initialise) return true;
    try {
      _initialise = await _speech.initialize(
        onError: (erreur) => onErreur?.call(_messageErreur(erreur)),
        onStatus: (statut) => onStatut?.call(statut),
      );
      if (!_initialise) {
        onErreur?.call(
          "La reconnaissance vocale n'est pas disponible sur ce téléphone. "
          'Vérifiez que le service vocal Google est activé.',
        );
      }
      return _initialise;
    } catch (e) {
      onErreur?.call('Impossible de démarrer le micro : $e');
      return false;
    }
  }

  /// Démarre une écoute. [onTexte] reçoit le texte partiel puis final.
  Future<bool> ecouter({
    required void Function(String texte, bool estFinal) onTexte,
    void Function(String)? onErreur,
    void Function(String)? onStatut,
    List<String> motsCles = const [],
    String locale = 'fr_FR',
  }) async {
    final pret = await initialiser(onErreur: onErreur, onStatut: onStatut);
    if (!pret) return false;
    if (_speech.isListening) await _speech.stop();
    await _speech.listen(
      onResult: (resultat) =>
          onTexte(resultat.recognizedWords, resultat.finalResult),
      listenOptions: stt.SpeechListenOptions(
        localeId: locale,
        partialResults: true,
        cancelOnError: true,
        listenFor: const Duration(seconds: 20),
        pauseFor: const Duration(seconds: 4),
        contextualPhrases: motsCles.isEmpty ? null : motsCles,
      ),
    );
    return true;
  }

  Future<void> arreter() => _speech.stop();

  Future<void> annuler() => _speech.cancel();

  String _messageErreur(SpeechRecognitionError erreur) {
    switch (erreur.errorMsg) {
      case 'error_no_match':
        return "Je n'ai pas reconnu de parole. Réessayez en parlant distinctement.";
      case 'error_speech_timeout':
        return "Je n'ai rien entendu. Rapprochez-vous du micro.";
      case 'error_network':
        return "La reconnaissance vocale a besoin d'Internet sur ce téléphone.";
      case 'error_audio':
        return 'Le micro est occupé ou indisponible.';
      case 'error_permission':
        return "Autorisez le micro pour utiliser l'appel par voix.";
      case 'error_busy':
        return 'Le micro est déjà utilisé par une autre application.';
      default:
        return 'Erreur micro : ${erreur.errorMsg}';
    }
  }
}
