# BookShare

Application Flutter de gestion d'une bibliothèque de quartier : catalogue,
prêts, réservations, événements et messagerie. Projet DEVMOB n° 15.

## Installation

Projet prévu pour Flutter 3.13 (Dart 3.1).

1. `flutter pub get`
2. **Android** : dans la console Firebase, ajouter une application Android
   `com.example.devmob_bookshare`, puis placer `google-services.json` dans
   `android/app/`.
3. **Authentication** : activer E-mail/Mot de passe, et Google si souhaité.
   Pour Google sur Android, ajouter l'empreinte SHA-1 de l'application.
4. **Firestore** : copier `firestore.rules` dans l'onglet Règles et publier.
5. **Storage** (facultatif) : l'activer et publier `storage.rules`. Sans
   Storage, les couvertures et les documents s'ajoutent par lien.
6. `flutter run`

### Premier bibliothécaire

Créer un compte dans l'application, puis dans Firestore, `users` > ce compte,
mettre `role` à `admin`. L'icône de l'espace bibliothécaire apparaît en haut à
droite. Dans Catalogue, « Importer les exemples » ajoute dix livres.

## Rôles

| Rôle | Droits |
| --- | --- |
| Visiteur | Aperçu du catalogue (8 livres sans compte), demande d'adhésion |
| Membre actif | Emprunts, réservations, avis, événements, messagerie |
| Bénévole | Catalogue, prêts, retours, adhésions, événements, modération |
| Bibliothécaire (`admin`) | Comme un bénévole, plus la gestion des droits |

## Architecture

MVC avec Provider :

- `models/` : données (livre, membre, prêt, réservation, événement, message)
- `services/` : accès à Firebase, PDF, scan, statistiques
- `providers/` : état de l'application, relié au compte connecté
- `views/` : écrans, un dossier par fonction
- `widgets/` et `utils/` : composants communs, thème, réglages

Les règles de la bibliothèque (durée d'un prêt, pénalité…) se changent dans
`lib/utils/constants.dart`.

## Fonctionnement d'un prêt

1. Le membre demande un livre disponible.
2. Un bénévole valide la demande, ou scanne le livre au comptoir.
3. Au retour, le livre est mis de côté pour le premier de la file d'attente,
   sinon il revient en rayon.

Les stocks changent dans des transactions Firestore.

## Notifications

Elles s'affichent en temps réel dans l'application. Sur mobile, les rappels de
retour sont aussi programmés sur le téléphone (`ReminderService`) et arrivent
même si l'application est fermée, sans forfait payant. Pour recevoir les autres
quand l'application est fermée, déployer `functions/` (forfait Blaze) avec
`firebase deploy --only functions`, ou envoyer un message au sujet `bookshare`
depuis Firebase Cloud Messaging.

## Langues

L'application existe en français et en anglais (Profil > Apparence et langue).
Les textes sont écrits en français dans le code avec `tr('…')` ; leur
traduction est dans `lib/l10n/en.dart`. Un test signale les oublis. Les
notifications enregistrées dans Firestore restent rédigées en français.

## Clubs de lecture

Profil > Clubs de lecture : un membre actif crée un groupe, d'autres le
rejoignent, et tous complètent la même liste de livres. Après une mise à jour,
republier `firestore.rules`, sinon les clubs sont refusés par Firebase.

## Documents

Le règlement, le formulaire d'adhésion et la fiche de prêt sont générés en PDF
par l'application. Leurs textes sont des modèles à adapter dans
`lib/services/library_forms.dart`.

## Maquette

Ouvrir `BookShare_Maquettes_Figma/prototype.html` dans un navigateur pour
parcourir la maquette. Les mêmes écrans SVG s'importent dans Figma.

## Tests et APK

    flutter test
    flutter build apk --release

Les tests utilisent une base Firestore simulée. Ils ne vérifient pas les règles
de sécurité, à contrôler dans la console Firebase.
