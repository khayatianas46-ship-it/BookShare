import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import '../models/loan.dart';
import '../utils/constants.dart';
import '../utils/formatters.dart';
import '../utils/i18n.dart';

class Reminder {
  final DateTime at;
  final String title;
  final String body;
  const Reminder(this.at, this.title, this.body);
}

/// Rappels à venir : un peu avant la date de retour, puis le lendemain si le
/// livre n'est pas rendu. Toujours à 9 h.
List<Reminder> plannedReminders(List<Loan> loans, DateTime now) {
  final reminders = <Reminder>[];
  for (final loan in loans) {
    final due = loan.dueAt;
    if (loan.status != 'en_cours' || due == null) continue;
    final before =
        DateTime(due.year, due.month, due.day - LibraryConfig.reminderDays, 9);
    final after = DateTime(due.year, due.month, due.day + 1, 9);
    if (before.isAfter(now)) {
      reminders.add(Reminder(
        before,
        tr('Retour bientôt'),
        tr('Pense à rendre « {0} » avant le {1}.',
            [loan.bookTitle, formatDate(due)]),
      ));
    }
    if (after.isAfter(now)) {
      reminders.add(Reminder(
        after,
        tr('Livre en retard'),
        tr('« {0} » devait être rendu le {1}.',
            [loan.bookTitle, formatDate(due)]),
      ));
    }
  }
  return reminders;
}

/// Programme les rappels sur le téléphone : ils arrivent même si
/// l'application est fermée, sans serveur.
class ReminderService {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> _queue = Future.value();

  /// Remplace tous les rappels. Les appels passent l'un après l'autre.
  Future<void> sync(List<Loan> loans) {
    if (kIsWeb) return Future.value();
    return _queue = _queue.then((_) => _replace(loans));
  }

  Future<void> _replace(List<Loan> loans) async {
    try {
      if (!_ready) {
        await _plugin.initialize(
          const InitializationSettings(
            android: AndroidInitializationSettings('@mipmap/ic_launcher'),
            // L'autorisation est demandée par PushService.
            iOS: DarwinInitializationSettings(
              requestAlertPermission: false,
              requestBadgePermission: false,
              requestSoundPermission: false,
            ),
          ),
        );
        _ready = true;
      }
      await _plugin.cancelAll();
      final reminders = plannedReminders(loans, DateTime.now());
      for (var i = 0; i < reminders.length; i++) {
        final reminder = reminders[i];
        await _plugin.zonedSchedule(
          i,
          reminder.title,
          reminder.body,
          tz.TZDateTime.from(reminder.at, tz.UTC),
          NotificationDetails(
            android: AndroidNotificationDetails(
              'rappels',
              tr('Rappels de retour'),
            ),
            iOS: const DarwinNotificationDetails(),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      }
    } catch (error) {
      debugPrint('Rappels indisponibles : $error');
    }
  }
}
