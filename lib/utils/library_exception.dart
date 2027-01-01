import 'package:firebase_core/firebase_core.dart' show FirebaseException;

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
        return 'Cette adresse e-mail possède déjà un compte.';
      case 'invalid-email':
        return 'Adresse e-mail invalide.';
      case 'weak-password':
        return 'Le mot de passe doit contenir au moins 6 caractères.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
      case 'INVALID_LOGIN_CREDENTIALS':
        return 'E-mail ou mot de passe incorrect.';
      case 'user-disabled':
        return 'Ce compte a été désactivé.';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessaie plus tard.';
      case 'network-request-failed':
      case 'unavailable':
        return 'Vérifie ta connexion Internet.';
      case 'operation-not-allowed':
        return 'Active ce mode de connexion dans Firebase Authentication.';
      case 'popup-closed-by-user':
      case 'web-context-canceled':
      case 'web-context-cancelled':
        return 'Connexion annulée.';
      case 'permission-denied':
      case 'unauthorized':
        return 'Action non autorisée pour ton compte.';
      default:
        return 'Erreur : ${error.message ?? error.code}';
    }
  }
  return 'Une erreur est survenue : $error';
}
