/// Réglages de la bibliothèque, regroupés ici pour être faciles à changer.
class LibraryConfig {
  static const int loanDays = 21;
  static const int renewDays = 14;
  static const int maxRenewals = 1;
  static const int maxActiveLoans = 5;
  static const int reminderDays = 2;
  static const int guestBookLimit = 8;

  /// Pénalité par jour de retard, en dinars.
  static const double penaltyPerDay = 0.2;
  static const String currency = 'DT';

  static const int maxUploadBytes = 5 * 1024 * 1024;
  static const List<String> imageExtensions = ['jpg', 'jpeg', 'png'];
  static const List<String> documentExtensions = ['pdf', 'jpg', 'jpeg', 'png'];
}

const List<String> bookCategories = [
  'Romans',
  'Classiques',
  'Science',
  'Histoire',
  'Jeunesse',
  'Poésie',
  'BD',
  'Autre',
];
