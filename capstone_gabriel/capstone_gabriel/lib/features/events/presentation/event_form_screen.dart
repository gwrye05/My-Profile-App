import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../maps/domain/map_location.dart';
import '../../maps/presentation/map_providers.dart';
import '../domain/event_item.dart';
import 'alarm_screen.dart';
import 'event_providers.dart';

class EventFormScreen extends ConsumerStatefulWidget {
  final String? eventId; // null = add, otherwise edit
  final DateTime? initialDate; // pre-selected day when adding
  final String? initialTitle;
  final String? initialLocation;
  final double? initialLat;
  final double? initialLng;
  const EventFormScreen({
    super.key,
    this.eventId,
    this.initialDate,
    this.initialTitle,
    this.initialLocation,
    this.initialLat,
    this.initialLng,
  });

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _location = TextEditingController();
  EventType _type = EventType.appointment;
  late DateTime _when; // local time
  EventItem? _existing;
  bool _busy = false;
  double? _lat;
  double? _lng;
  DateTime? _reminderAt; // UTC

  @override
  void initState() {
    super.initState();
    final now = DateTime.now().add(const Duration(hours: 1));
    final base = widget.initialDate;
    _when = base == null
        ? DateTime(now.year, now.month, now.day, now.hour)
        : DateTime(base.year, base.month, base.day, now.hour);

    _title.text = widget.initialTitle ?? '';
    _location.text = widget.initialLocation ?? '';
    _lat = widget.initialLat;
    _lng = widget.initialLng;

    final id = widget.eventId;
    if (id != null) {
      final list = ref.read(eventsProvider).valueOrNull ?? [];
      for (final e in list) {
        if (e.eventId == id) {
          _existing = e;
          _title.text = e.title;
          _location.text = e.location;
          _type = e.type;
          _when = e.timeInfo.toLocal();
          _lat = e.latitude;
          _lng = e.longitude;
          _reminderAt = e.reminderAt;
        }
      }
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _location.dispose();
    super.dispose();
  }

  /// Changes the start time and moves any reminder by the same amount.
  void _setWhen(DateTime next) {
    final delta = next.difference(_when);
    setState(() {
      if (_reminderAt != null) _reminderAt = _reminderAt!.add(delta);
      _when = next;
    });
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d != null) {
      _setWhen(DateTime(d.year, d.month, d.day, _when.hour, _when.minute));
    }
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(_when));
    if (t != null) {
      _setWhen(DateTime(_when.year, _when.month, _when.day, t.hour, t.minute));
    }
  }

  Future<void> _pickOnMap() async {
    final loc = await context.push<MapLocation>('/map/pick');
    if (loc != null) {
      setState(() {
        _location.text = loc.address;
        _lat = loc.latitude;
        _lng = loc.longitude;
      });
    }
  }

  Future<void> _openAlarm() async {
    final title = _title.text.trim();
    final result = await context.push<AlarmResult>(
      '/alarm',
      extra: AlarmArgs(
        title: title.isEmpty ? 'Untitled' : title,
        start: _when,
        current: _reminderAt,
      ),
    );
    if (result != null) setState(() => _reminderAt = result.reminderAt);
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final user = ref.read(authStateProvider).valueOrNull;
    if (user == null) return;

    setState(() => _busy = true);
    try {
      final address = _location.text.trim();
      var lat = _lat;
      var lng = _lng;
      // Typed address without coordinates: look them up (best effort).
      if (address.isNotEmpty && lat == null) {
        try {
          final hit = await ref
              .read(mapRepositoryProvider)
              .search(address)
              .timeout(const Duration(seconds: 6));
          lat = hit?.latitude;
          lng = hit?.longitude;
        } catch (_) {}
      }

      final item = EventItem(
        eventId: _existing?.eventId ?? newEventId(),
        title: _title.text.trim(),
        type: _type,
        location: address,
        timeInfo: _when.toUtc(),
        userId: _existing?.userId ?? user.uid,
        latitude: lat,
        longitude: lng,
        reminderAt: _reminderAt,
      );
      await ref.read(eventsProvider.notifier).save(item);
      if (mounted) context.pop();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this item?'),
        content: Text(_existing!.title),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(eventsProvider.notifier).remove(_existing!);
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final editing = _existing != null;
    return AppScaffold(
      title: editing ? 'Edit item' : 'Add item',
      showBottomNav: false,
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 16),
          children: [
            SegmentedButton<EventType>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                    value: EventType.appointment, label: Text('Appointment')),
                ButtonSegment(value: EventType.event, label: Text('Event')),
                ButtonSegment(
                    value: EventType.deadline, label: Text('Deadline')),
              ],
              selected: {_type},
              onSelectionChanged: (s) => setState(() => _type = s.first),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Title'),
              textInputAction: TextInputAction.next,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _location,
              // Typing a new address clears old coordinates; setting
              // controller.text from the map picker does not trigger this.
              onChanged: (_) {
                _lat = null;
                _lng = null;
              },
              decoration: InputDecoration(
                labelText: 'Location',
                helperText: 'Full street address (used for the map)',
                suffixIcon: IconButton(
                  tooltip: 'Pick on map',
                  icon: const Icon(Icons.map_outlined),
                  onPressed: _pickOnMap,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today, size: 18),
                    label: Text(DateFormat('EEE, MMM d, y').format(_when)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.access_time, size: 18),
                    label: Text(DateFormat.jm().format(_when)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(Icons.alarm),
                title: const Text('Reminder'),
                subtitle: Text(_reminderAt == null
                    ? 'None'
                    : DateFormat('EEE, MMM d · h:mm a')
                        .format(_reminderAt!.toLocal())),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openAlarm,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: Text(editing ? 'Save changes' : 'Save'),
            ),
            if (editing)
              TextButton(
                onPressed: _delete,
                style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error),
                child: const Text('Delete'),
              ),
          ],
        ),
      ),
    );
  }
}