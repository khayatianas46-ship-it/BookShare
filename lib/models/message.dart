import '../utils/formatters.dart';
import '../utils/i18n.dart';

class Conversation {
  final String id;

  /// 'support' (membre et bibliothèque) ou 'direct' (deux membres).
  final String type;
  final List<String> participants;
  final Map<String, String> names;
  final String lastMessage;
  final DateTime? updatedAt;

  /// Identifiants des lecteurs en retard ('staff' pour l'équipe).
  final List<String> unreadFor;

  const Conversation({
    required this.id,
    required this.type,
    required this.participants,
    this.names = const {},
    this.lastMessage = '',
    this.updatedAt,
    this.unreadFor = const [],
  });

  factory Conversation.fromMap(String id, Map<String, dynamic> data) {
    final rawNames = data['names'];
    return Conversation(
      id: id,
      type: readString(data['type'], 'direct'),
      participants: readStrings(data['participants']),
      names: rawNames is Map
          ? rawNames.map((k, v) => MapEntry(k.toString(), v.toString()))
          : const {},
      lastMessage: readString(data['lastMessage']),
      updatedAt: readDate(data['updatedAt']),
      unreadFor: readStrings(data['unreadFor']),
    );
  }

  static String supportId(String uid) => 'support_$uid';

  static String directId(String a, String b) {
    final ids = [a, b]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  bool get isSupport => type == 'support';

  String titleFor(String uid) {
    if (isSupport && participants.contains(uid)) return tr('Bibliothèque');
    for (final id in participants) {
      if (id != uid) return names[id] ?? tr('Membre');
    }
    return tr('Conversation');
  }

  /// Clé utilisée dans [unreadFor] pour cette personne.
  String readerKey(String uid) => participants.contains(uid) ? uid : 'staff';

  bool isUnread(String uid) => unreadFor.contains(readerKey(uid));
}

class Message {
  final String id;
  final String senderId;
  final String senderName;
  final String text;
  final DateTime? createdAt;

  const Message({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.text,
    this.createdAt,
  });

  factory Message.fromMap(String id, Map<String, dynamic> data) => Message(
        id: id,
        senderId: readString(data['senderId']),
        senderName: readString(data['senderName'], 'Membre'),
        text: readString(data['text']),
        createdAt: readDate(data['createdAt']),
      );
}

/// Contact visible dans l'annuaire (nom seulement, pas d'e-mail).
class Contact {
  final String id;
  final String name;
  const Contact(this.id, this.name);
}
