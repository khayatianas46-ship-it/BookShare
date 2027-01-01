import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/models.dart';

class ChatService {
  final FirebaseFirestore _db;
  ChatService({FirebaseFirestore? db}) : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _conversations =>
      _db.collection('conversations');

  List<Conversation> _toList(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      snapshot.docs.map((d) => Conversation.fromMap(d.id, d.data())).toList();

  Stream<List<Conversation>> watchMine(String uid) => _conversations
      .where('participants', arrayContains: uid)
      .snapshots()
      .map(_toList);

  /// Demandes adressées à la bibliothèque, visibles par toute l'équipe.
  Stream<List<Conversation>> watchSupport() => _conversations
      .where('type', isEqualTo: 'support')
      .snapshots()
      .map(_toList);

  Stream<List<Message>> watchMessages(String conversationId) => _conversations
      .doc(conversationId)
      .collection('messages')
      .orderBy('createdAt', descending: true)
      .limit(200)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs.map((d) => Message.fromMap(d.id, d.data())).toList(),
      );

  Future<List<Contact>> contacts(String myUid) async {
    final snapshot = await _db.collection('directory').get();
    final contacts = snapshot.docs
        .where((d) => d.id != myUid)
        .map((d) => Contact(d.id, d.data()['name']?.toString() ?? 'Membre'))
        .toList();
    contacts.sort(
      (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
    );
    return contacts;
  }

  /// Conversation entre un membre et l'équipe.
  Future<Conversation> openSupport(String memberId, String memberName) => _open(
        Conversation(
          id: Conversation.supportId(memberId),
          type: 'support',
          participants: [memberId],
          names: {memberId: memberName},
        ),
      );

  Future<Conversation> openDirect(Member me, Contact other) => _open(
        Conversation(
          id: Conversation.directId(me.id, other.id),
          type: 'direct',
          participants: [me.id, other.id],
          names: {me.id: me.name, other.id: other.name},
        ),
      );

  Future<Conversation> _open(Conversation conversation) async {
    final ref = _conversations.doc(conversation.id);
    final snapshot = await ref.get();
    final data = snapshot.data();
    if (data != null) return Conversation.fromMap(snapshot.id, data);
    await ref.set({
      'type': conversation.type,
      'participants': conversation.participants,
      'names': conversation.names,
      'lastMessage': '',
      'unreadFor': <String>[],
      'updatedAt': FieldValue.serverTimestamp(),
    });
    return conversation;
  }

  Future<void> send(Conversation conversation, Member sender, String text) {
    final key = conversation.readerKey(sender.id);
    final recipients = [
      ...conversation.participants,
      if (conversation.isSupport) 'staff',
    ].where((id) => id != key).toList();
    final ref = _conversations.doc(conversation.id);
    final batch = _db.batch();
    batch.set(ref.collection('messages').doc(), {
      'senderId': sender.id,
      'senderName': sender.name,
      'text': text,
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(ref, {
      'lastMessage': text.length > 80 ? '${text.substring(0, 80)}…' : text,
      'updatedAt': FieldValue.serverTimestamp(),
      'unreadFor': recipients,
    });
    return batch.commit();
  }

  Future<void> markRead(Conversation conversation, String uid) =>
      _conversations.doc(conversation.id).update({
        'unreadFor': FieldValue.arrayRemove([conversation.readerKey(uid)]),
      });

  Future<void> deleteMessage(String conversationId, String messageId) =>
      _conversations
          .doc(conversationId)
          .collection('messages')
          .doc(messageId)
          .delete();
}
