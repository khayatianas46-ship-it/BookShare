import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';
import '../utils/library_exception.dart';
import '../utils/i18n.dart';
import 'sample_events.dart';

class EventService {
  final FirebaseFirestore _db;
  EventService({FirebaseFirestore? db})
      : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _events =>
      _db.collection('events');
  CollectionReference<Map<String, dynamic>> get _registrations =>
      _db.collection('eventRegistrations');

  Stream<List<LibraryEvent>> watchEvents() =>
      _events.orderBy('date').snapshots().map(
            (snapshot) => snapshot.docs
                .map((d) => LibraryEvent.fromMap(d.id, d.data()))
                .toList(),
          );

  Stream<List<EventRegistration>> watchMine(String uid) => _registrations
      .where('userId', isEqualTo: uid)
      .snapshots()
      .map(_toRegistrations);

  Stream<List<EventRegistration>> watchParticipants(String eventId) =>
      _registrations
          .where('eventId', isEqualTo: eventId)
          .snapshots()
          .map(_toRegistrations);

  List<EventRegistration> _toRegistrations(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) =>
      snapshot.docs
          .map((d) => EventRegistration.fromMap(d.id, d.data()))
          .toList();

  Future<void> save(LibraryEvent event, String uid) async {
    final data = <String, dynamic>{
      'title': event.title,
      'description': event.description,
      'location': event.location,
      'date': Timestamp.fromDate(event.date),
      'capacity': event.capacity,
    };
    if (event.id.isEmpty) {
      await _events.add({
        ...data,
        'registeredCount': 0,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      return;
    }
    await _db.runTransaction((tx) async {
      final snapshot = await tx.get(_events.doc(event.id));
      final registered = (snapshot.data()?['registeredCount'] ?? 0) as num;
      if (event.capacity < registered) {
        throw LibraryException(tr('Il y a déjà {0} inscrits.', [registered]));
      }
      tx.update(snapshot.reference, data);
    });
  }

  Future<void> importSamples(String uid) async {
    for (final event in sampleEvents(DateTime.now())) {
      await save(event, uid);
    }
  }

  Future<void> register(LibraryEvent event, Member member) {
    final eventRef = _events.doc(event.id);
    final registrationRef = _registrations.doc('${event.id}_${member.id}');
    return _db.runTransaction((tx) async {
      final eventSnapshot = await tx.get(eventRef);
      final registration = await tx.get(registrationRef);
      if (!eventSnapshot.exists) {
        throw LibraryException(tr('Cet événement n’existe plus.'));
      }
      if (registration.exists) {
        throw LibraryException(tr('Tu es déjà inscrit à cet événement.'));
      }
      final current =
          LibraryEvent.fromMap(eventSnapshot.id, eventSnapshot.data()!);
      if (current.isFull) {
        throw LibraryException(tr('Toutes les places sont réservées.'));
      }
      tx.set(registrationRef, {
        'eventId': event.id,
        'userId': member.id,
        'userName': member.name,
        'createdAt': FieldValue.serverTimestamp(),
      });
      tx.update(eventRef, {'registeredCount': current.registeredCount + 1});
    });
  }

  Future<void> unregister(LibraryEvent event, String uid) {
    final eventRef = _events.doc(event.id);
    final registrationRef = _registrations.doc('${event.id}_$uid');
    return _db.runTransaction((tx) async {
      final eventSnapshot = await tx.get(eventRef);
      final registration = await tx.get(registrationRef);
      if (!registration.exists) return;
      tx.delete(registrationRef);
      if (eventSnapshot.exists) {
        final count = LibraryEvent.fromMap(
          eventSnapshot.id,
          eventSnapshot.data()!,
        ).registeredCount;
        tx.update(eventRef, {'registeredCount': count > 0 ? count - 1 : 0});
      }
    });
  }

  /// Supprime l'événement et ses inscriptions. Renvoie les inscrits, pour les
  /// prévenir.
  Future<List<String>> delete(LibraryEvent event) async {
    final registrations =
        await _registrations.where('eventId', isEqualTo: event.id).get();
    final batch = _db.batch();
    for (final doc in registrations.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_events.doc(event.id));
    await batch.commit();
    return registrations.docs
        .map((d) => d.data()['userId'].toString())
        .toList();
  }
}
