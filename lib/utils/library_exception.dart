import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'i18n.dart';

/// Erreur métier dont le message peut être montré à l'utilisateur.
class LibraryException implements Exception {
  final String message;
  const LibraryException(this.message);

  @override
  String toString() => message;
}

/// Traduit une erreur technique en message clair.
String errorMessage(Object error) {
  if (error is LibraryException) return error.message;
  if (error is FirebaseException) {
    switch (error.code) {
      case 'email-already-in-use':
        return tr('Cette adresse e-mail possède déjà un compte.');
      case 'invalid-email':
        return tr('Adresse e-mail invalide.');
      case 'weak-password':
        return tr('Le mot de passe doit contenir au moins 6 caractères.');
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return tr('E-mail ou mot de passe incorrect.');
      case 'user-disabled':
        return tr('Ce compte a été désactivé.');
      case 'too-many-requests':
        return tr('Trop de tentatives. Réessaie plus tard.');
      case 'network-request-failed':
      case 'unavailable':
        return tr('Vérifie ta connexion Internet.');
      case 'operation-not-allowed':
        return tr('Active ce mode de connexion dans Firebase Authentication.');
      case 'popup-closed-by-user':
      case 'web-context-canceled':
      case 'web-context-cancelled':
        return tr('Connexion annulée.');
      case 'permission-denied':
      case 'unauthorized':
        return tr('Action non autorisée pour ton compte.');
      default:
        return tr('Erreur : {0}', [error.message ?? error.code]);
    }
  }
  return tr('Une erreur est survenue : {0}', [error]);
}
