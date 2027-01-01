import '../utils/formatters.dart';

class LibraryEvent {
  final String id;
  final String title;
  final String description;
  final String location;
  final DateTime date;
  final int capacity;
  final int registeredCount;

  const LibraryEvent({
    this.id = '',
    required this.title,
    required this.description,
    required this.location,
    required this.date,
    required this.capacity,
    this.registeredCount = 0,
  });

  factory LibraryEvent.fromMap(String id, Map<String, dynamic> data) =>
      LibraryEvent(
        id: id,
        title: readString(data['title'], 'Événement'),
        description: readString(data['description']),
        location: readString(data['location'], 'Lieu à préciser'),
        date: readDate(data['date']) ?? DateTime.now(),
        capacity: readInt(data['capacity']),
        registeredCount: readInt(data['registeredCount']),
      );

  bool get isFull => registeredCount >= capacity;
  bool isPast(DateTime now) => date.isBefore(now);
}

class EventRegistration {
  final String id;
  final String eventId;
  final String userId;
  final String userName;

  const EventRegistration({
    required this.id,
    required this.eventId,
    required this.userId,
    this.userName = '',
  });

  factory EventRegistration.fromMap(String id, Map<String, dynamic> data) =>
      EventRegistration(
        id: id,
        eventId: readString(data['eventId']),
        userId: readString(data['userId']),
        userName: readString(data['userName'], 'Membre'),
      );
}
