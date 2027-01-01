import '../models/models.dart';
import '../services/chat_service.dart';
import '../services/event_service.dart';
import '../services/notification_service.dart';
import 'bound_provider.dart';

class EventsProvider extends BoundProvider {
  final EventService service;
  EventsProvider(this.service);

  List<LibraryEvent> events = [];
  Set<String> registeredIds = {};
  bool loading = true;

  void bind(Member? member) {
    rebind('${member?.id}', () {
      if (member == null) return;
      listen(service.watchEvents(), (List<LibraryEvent> data) {
        events = data;
        loading = false;
      });
      listen(
        service.watchMine(member.id),
        (List<EventRegistration> data) =>
            registeredIds = data.map((r) => r.eventId).toSet(),
      );
    });
  }

  @override
  void reset() {
    events = [];
    registeredIds = {};
    loading = true;
  }

  List<LibraryEvent> onDay(DateTime day) => events
      .where(
        (e) =>
            e.date.year == day.year &&
            e.date.month == day.month &&
            e.date.day == day.day,
      )
      .toList();
}

class ChatProvider extends BoundProvider {
  final ChatService service;
  ChatProvider(this.service);

  List<Conversation> _mine = [];
  List<Conversation> _support = [];
  String _uid = '';
  bool loading = true;

  void bind(Member? member) {
    rebind('${member?.id}/${member?.isStaff}', () {
      if (member == null) return;
      _uid = member.id;
      listen(service.watchMine(member.id), (List<Conversation> data) {
        _mine = data;
        loading = false;
      });
      if (member.isStaff) {
        listen(
          service.watchSupport(),
          (List<Conversation> data) => _support = data,
        );
      }
    });
  }

  @override
  void reset() {
    _mine = [];
    _support = [];
    _uid = '';
    loading = true;
  }

  List<Conversation> get conversations {
    final byId = {
      for (final c in [..._mine, ..._support]) c.id: c,
    };
    final now = DateTime.now();
    // Une conversation ouverte mais encore vide n'est pas affichée.
    return byId.values.where((c) => c.lastMessage.isNotEmpty).toList()
      ..sort((a, b) => (b.updatedAt ?? now).compareTo(a.updatedAt ?? now));
  }

  int get unreadCount =>
      _uid.isEmpty ? 0 : conversations.where((c) => c.isUnread(_uid)).length;
}

class NotificationsProvider extends BoundProvider {
  final NotificationService service;
  NotificationsProvider(this.service);

  List<AppNotification> items = [];
  String _uid = '';

  void bind(Member? member) {
    rebind('${member?.id}', () {
      if (member == null) return;
      _uid = member.id;
      listen(
        service.watch(member.id),
        (List<AppNotification> data) => items = data,
      );
    });
  }

  @override
  void reset() {
    items = [];
    _uid = '';
  }

  int get unreadCount => items.where((n) => !n.read).length;

  Future<void> markAllRead() => service.markAllRead(_uid, items);

  /// Retire tout de suite la ligne balayée, puis la supprime en base.
  Future<void> delete(String id) {
    items = items.where((n) => n.id != id).toList();
    refresh();
    return service.delete(_uid, id);
  }
}
