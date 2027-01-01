import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../models/models.dart';
import '../../providers/activity_providers.dart';
import '../../providers/auth_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../shell/main_shell.dart';
import 'event_form_page.dart';

class EventsPage extends StatefulWidget {
  final VoidCallback onLogin;
  const EventsPage({super.key, required this.onLogin});

  @override
  State<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends State<EventsPage> {
  DateTime _focused = DateTime.now();
  DateTime? _selected;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    if (auth.member == null) {
      return LoginRequired(
        message: 'Connecte-toi pour voir les événements et t’inscrire.',
        onLogin: widget.onLogin,
      );
    }
    final provider = context.watch<EventsProvider>();
    final now = DateTime.now();
    final day = _selected;
    final events = day == null
        ? provider.events.where((e) => !e.isPast(now)).toList()
        : provider.onDay(day);
    final colors = Theme.of(context).colorScheme;

    return CenteredList(
      children: [
        const PageHeader(
          title: 'Événements',
          subtitle: 'Partageons le plaisir de lire ensemble.',
        ),
        if (auth.isStaff)
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: FilledButton.icon(
              onPressed: () => push<void>(context, const EventFormPage()),
              icon: const Icon(Icons.add_rounded),
              label: const Text('Publier un événement'),
            ),
          ),
        Panel(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
          child: TableCalendar<LibraryEvent>(
            locale: 'fr_FR',
            firstDay: DateTime.utc(2024),
            lastDay: DateTime.utc(2035, 12, 31),
            focusedDay: _focused,
            startingDayOfWeek: StartingDayOfWeek.monday,
            availableGestures: AvailableGestures.horizontalSwipe,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: colors.primary.withOpacity(0.45),
                shape: BoxShape.circle,
              ),
              selectedDecoration: BoxDecoration(
                color: colors.primary,
                shape: BoxShape.circle,
              ),
              markerDecoration: BoxDecoration(
                color: colors.tertiary,
                shape: BoxShape.circle,
              ),
            ),
            eventLoader: provider.onDay,
            selectedDayPredicate: (d) => isSameDay(d, _selected),
            onDaySelected: (selected, focused) => setState(() {
              // Un deuxième appui sur le même jour retire le filtre.
              _selected = isSameDay(selected, _selected) ? null : selected;
              _focused = focused;
            }),
            onPageChanged: (focused) => _focused = focused,
          ),
        ),
        SectionTitle(
          day == null ? 'À venir' : 'Le ${formatDate(day)}',
        ),
        if (provider.error != null)
          Text(provider.error!)
        else if (provider.loading)
          const Center(child: CircularProgressIndicator())
        else if (events.isEmpty)
          const EmptyState(
            icon: Icons.event_available_rounded,
            title: 'Aucun événement',
            message: 'Les prochains ateliers et lectures apparaîtront ici.',
          ),
        for (final event in events)
          _EventCard(
            event: event,
            registered: provider.registeredIds.contains(event.id),
          ),
      ],
    );
  }
}

class _EventCard extends StatelessWidget {
  final LibraryEvent event;
  final bool registered;
  const _EventCard({required this.event, required this.registered});

  Future<void> _delete(BuildContext context) async {
    final service = context.read<EventsProvider>().service;
    final notifications = context.read<NotificationService>();
    final ok = await confirm(
      context,
      'Supprimer cet événement ?',
      message: event.registeredCount > 0
          ? 'Les ${event.registeredCount} inscrit(s) seront prévenus.'
          : 'Cette action est définitive.',
      action: 'Supprimer',
    );
    if (!ok || !context.mounted) return;
    await runAction(
      context,
      () async {
        final users = await service.delete(event);
        await notifications.notifyMany(
          users,
          title: 'Événement annulé',
          body: '« ${event.title} » n’aura pas lieu.',
          type: 'evenement',
        );
      },
      success: 'Événement supprimé.',
    );
  }

  void _showParticipants(BuildContext context) {
    final service = context.read<EventsProvider>().service;
    showModalBottomSheet<void>(
      context: context,
      builder: (_) => StreamBuilder<List<EventRegistration>>(
        stream: service.watchParticipants(event.id),
        builder: (context, snapshot) {
          final people = snapshot.data ?? const <EventRegistration>[];
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Inscrits (${people.length})',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              for (final person in people)
                ListTile(
                  leading: CircleAvatar(child: Text(initials(person.userName))),
                  title: Text(person.userName),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AppAuthProvider>();
    final member = auth.member;
    final service = context.read<EventsProvider>().service;
    final colors = Theme.of(context).colorScheme;
    final past = event.isPast(DateTime.now());

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 56,
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(
                  children: [
                    Text(
                      '${event.date.day}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    Text(
                      DateFormat('MMM', 'fr_FR').format(event.date),
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      event.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${formatDateTime(event.date)}\n${event.location}',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(event.description),
          const SizedBox(height: 8),
          Text(
            '${event.registeredCount} / ${event.capacity} places réservées',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (past)
                const StatusBadge('Terminé', Color(0xFF5B6B7B))
              else if (registered && member != null)
                OutlinedButton.icon(
                  onPressed: () => runAction(
                    context,
                    () => service.unregister(event, member.id),
                    success: 'Inscription annulée.',
                  ),
                  icon: const Icon(Icons.check_circle_rounded),
                  label: const Text('Inscrit · Se désinscrire'),
                )
              else if (member != null)
                FilledButton(
                  onPressed: event.isFull || !auth.isActive
                      ? null
                      : () => runAction(
                            context,
                            () => service.register(event, member),
                            success: 'Inscription confirmée !',
                          ),
                  child: Text(
                    event.isFull
                        ? 'Complet'
                        : auth.isActive
                            ? 'S’inscrire'
                            : 'Réservé aux membres',
                  ),
                ),
              if (auth.isStaff) ...[
                IconButton(
                  tooltip: 'Inscrits',
                  onPressed: () => _showParticipants(context),
                  icon: const Icon(Icons.groups_outlined),
                ),
                IconButton(
                  tooltip: 'Modifier',
                  onPressed: () =>
                      push<void>(context, EventFormPage(event: event)),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: 'Supprimer',
                  onPressed: () => _delete(context),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
