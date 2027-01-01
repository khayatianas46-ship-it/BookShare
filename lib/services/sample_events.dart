import '../models/library_event.dart';

/// Événements d'exemple, placés dans les semaines qui suivent [now].
List<LibraryEvent> sampleEvents(DateTime now) {
  DateTime at(int days, int hour) =>
      DateTime(now.year, now.month, now.day + days, hour);
  return [
    LibraryEvent(
      title: 'Heure du conte',
      description: 'Une matinée de lecture pour les petits et les grands, '
          'dans une ambiance conviviale.',
      location: 'Espace jeunesse',
      date: at(7, 10),
      capacity: 20,
    ),
    LibraryEvent(
      title: 'Atelier créatif',
      description: 'Crée ton marque-page personnalisé et repars avec ta '
          'création.',
      location: 'Salle d’activités',
      date: at(14, 14),
      capacity: 12,
    ),
    LibraryEvent(
      title: 'Rencontre du club de lecture',
      description: 'Chacun présente un livre qu’il a aimé en cinq minutes.',
      location: 'Salle de lecture',
      date: at(21, 17),
      capacity: 15,
    ),
  ];
}
