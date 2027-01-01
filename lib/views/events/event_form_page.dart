import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/activity_providers.dart';
import '../../providers/admin_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/notification_service.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../../utils/i18n.dart';

class EventFormPage extends StatefulWidget {
  final LibraryEvent? event;
  const EventFormPage({super.key, this.event});

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.event?.title);
  late final _description =
      TextEditingController(text: widget.event?.description);
  late final _location = TextEditingController(text: widget.event?.location);
  late final _capacity =
      TextEditingController(text: '${widget.event?.capacity ?? 10}');
  late DateTime _date =
      widget.event?.date ?? DateTime.now().add(const Duration(days: 7));
  bool _invite = true;
  bool _saving = false;

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _location.dispose();
    _capacity.dispose();
    super.dispose();
  }

  Future<void> _chooseDate() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _date.isBefore(now) ? now : _date,
      firstDate: now,
      lastDate: now.add(const Duration(days: 730)),
    );
    if (date == null) return;
    if (!mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_date),
    );
    if (time == null) return;
    if (!mounted) return;
    setState(() {
      _date = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_date.isAfter(DateTime.now())) {
      showMessage(context, tr('Choisis une date dans le futur.'));
      return;
    }
    final service = context.read<EventsProvider>().service;
    final notifications = context.read<NotificationService>();
    final uid = context.read<AppAuthProvider>().member!.id;
    final targets = context
        .read<AdminProvider>()
        .members
        .where((m) => m.isActive && m.id != uid)
        .map((m) => m.id)
        .toList();
    final event = LibraryEvent(
      id: widget.event?.id ?? '',
      title: _title.text.trim(),
      description: _description.text.trim(),
      location: _location.text.trim(),
      date: _date,
      capacity: int.parse(_capacity.text),
    );
    setState(() => _saving = true);
    final ok = await runAction(
      context,
      () async {
        await service.save(event, uid);
        if (widget.event == null && _invite) {
          await notifications.notifyMany(
            targets,
            title: 'Nouvel événement',
            body: '${event.title}, ${formatDateTime(event.date)}',
            type: 'evenement',
          );
        }
      },
      success: tr('Événement enregistré.'),
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    // Garde la liste des membres chargée, pour les invitations.
    context.watch<AdminProvider>();
    const gap = SizedBox(height: 14);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.event == null
              ? tr('Nouvel événement')
              : tr('Modifier l’événement'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: CenteredList(
          children: [
            TextFormField(
              controller: _title,
              decoration: InputDecoration(labelText: tr('Titre')),
              validator: requiredField,
            ),
            gap,
            TextFormField(
              controller: _description,
              maxLines: 4,
              decoration: InputDecoration(labelText: tr('Description')),
              validator: requiredField,
            ),
            gap,
            TextFormField(
              controller: _location,
              decoration: InputDecoration(labelText: tr('Lieu')),
              validator: requiredField,
            ),
            gap,
            TextFormField(
              controller: _capacity,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: tr('Nombre de places')),
              validator: (value) => (int.tryParse(value ?? '') ?? 0) < 1
                  ? tr('Saisis un nombre supérieur à zéro.')
                  : null,
            ),
            gap,
            OutlinedButton.icon(
              onPressed: _chooseDate,
              icon: const Icon(Icons.calendar_month_rounded),
              label: Text(formatDateTime(_date)),
            ),
            if (widget.event == null)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(tr('Inviter tous les membres actifs')),
                value: _invite,
                onChanged: (value) => setState(() => _invite = value),
              ),
            gap,
            FilledButton(
              onPressed: _saving ? null : _save,
              child: Text(_saving ? tr('Enregistrement…') : tr('Enregistrer')),
            ),
          ],
        ),
      ),
    );
  }
}
