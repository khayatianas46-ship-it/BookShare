import '../utils/constants.dart';

/// Document type fourni avec l'application, généré en PDF.
class LibraryForm {
  final String title;
  final String fileName;

  /// Chaque ligne est un paragraphe. Une ligne finie par « : » devient un
  /// champ à remplir.
  final List<String> lines;
  const LibraryForm(this.title, this.fileName, this.lines);
}

/// Textes modèles, à adapter par la bibliothèque. Les durées et montants
/// viennent de [LibraryConfig] pour rester justes.
final List<LibraryForm> libraryForms = [
  LibraryForm('Règlement intérieur', 'reglement.pdf', [
    '1. La consultation du catalogue est ouverte à tous. L’emprunt est '
        'réservé aux membres dont l’adhésion est validée.',
    '2. Chaque membre peut avoir ${LibraryConfig.maxActiveLoans} prêts en '
        'même temps, pour ${LibraryConfig.loanDays} jours.',
    '3. Un prêt peut être prolongé ${LibraryConfig.maxRenewals} fois de '
        '${LibraryConfig.renewDays} jours, si personne n’attend le livre.',
    '4. Un retard coûte ${LibraryConfig.penaltyPerDay.toStringAsFixed(2)} '
        '${LibraryConfig.currency} par jour et par livre.',
    '5. Un livre réservé est remis au premier membre de la file d’attente.',
    '6. Tout livre endommagé doit être signalé à l’équipe.',
    '7. Les échanges entre membres restent respectueux. L’équipe peut '
        'retirer un message ou un avis, et suspendre un compte.',
  ]),
  const LibraryForm('Formulaire d’adhésion', 'adhesion.pdf', [
    'Nom et prénom :',
    'Adresse :',
    'Téléphone :',
    'E-mail :',
    'Genres favoris :',
    'J’ai lu le règlement intérieur et je l’accepte.',
    'Date et signature :',
  ]),
  const LibraryForm('Fiche de prêt', 'fiche_pret.pdf', [
    'Membre :',
    'Titre du livre :',
    'Auteur :',
    'ISBN ou code-barres :',
    'Date d’emprunt :',
    'Date de retour prévue :',
    'État du livre :',
    'Signature du membre :',
    'Signature du bénévole :',
  ]),
];
