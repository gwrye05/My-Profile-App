import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_scaffold.dart';
import 'event_providers.dart';

class AlarmArgs {
  final String title;
  final DateTime start; // when the item starts
  final DateTime? current; // existing reminder time, if any
  const AlarmArgs({required this.title, required this.start, this.current});
}

class AlarmResult {
  final DateTime? reminderAt; // UTC; null means no reminder
  const AlarmResult(this.reminderAt);
}

class AlarmScreen extends ConsumerStatefulWidget {
  final AlarmArgs args;
  const AlarmScreen({super.key, required this.args});

  @override
  ConsumerState<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends ConsumerState<AlarmScreen> {
  static const _presets = <(String, Duration?)>[
    ('None', null),
    ('At start time', Duration.zero),
    ('10 minutes before', Duration(minutes: 10)),
    ('30 minutes before', Duration(minutes: 30)),
    ('1 day before', Duration(days: 1)),
  ];

  late final DateTime _start = widget.args.start.toLocal();
  late DateTime? _at = widget.args.current?.toLocal() ??
      _start.subtract(const Duration(minutes: 30));
  bool? _allowed;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadPermission();
  }

  Future<void> _loadPermission() async {
    final ok = await ref.read(reminderServiceProvider).notificationsAllowed();
    if (mounted) setState(() => _allowed = ok);
  }

  Future<void> _allow() async {
    final ok = await ref.read(reminderServiceProvider).requestPermission();
    if (mounted) setState(() => _allowed = ok);
  }

  /// Index of the matching preset, or null when the time is custom.
  int? get _presetIndex {
    final at = _at;
    if (at == null) return 0;
    for (var i = 1; i < _presets.length; i++) {
      if (_start.subtract(_presets[i].$2!).isAtSameMomentAs(at)) return i;
    }
    return null;
  }

  void _choose(int i) {
    final offset = _presets[i].$2;
    setState(() => _at = offset == null ? null : _start.subtract(offset));
  }

  Future<void> _pickCustom() async {
    final base = _at ?? _start;
    final d = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay.fromDateTime(base));
    if (t == null) return;
    setState(
        () => _at = DateTime(d.year, d.month, d.day, t.hour, t.minute));
  }

  Future<void> _apply() async {
    setState(() => _busy = true);
    if (_at != null && _allowed != true) {
      final ok = await ref.read(reminderServiceProvider).requestPermission();
      if (!mounted) return;
      if (!ok) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Notifications are off, so this reminder will not '
              'alert you until you allow them in device Settings.'),
        ));
      }
    }
    if (mounted) context.pop(AlarmResult(_at?.toUtc()));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final at = _at;
    final past = at != null && !at.isAfter(DateTime.now());
    final index = _presetIndex;

    return AppScaffold(
      title: 'Set an alarm',
      showBottomNav: false,
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          Text(widget.args.title,
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          Text(
            '${DateFormat('EEE, MMM d').format(_start)} · '
            'Starts at ${DateFormat.jm().format(_start)}',
            style: t.bodySmall?.copyWith(color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < _presets.length; i++) ...[
                  ListTile(
                    selected: index == i,
                    selectedTileColor: AppColors.primary.withAlpha(25),
                    title: Text(_presets[i].$1),
                    trailing: Icon(index == i
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked),
                    onTap: () => _choose(i),
                  ),
                  if (i < _presets.length - 1) const Divider(height: 1),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text('Custom alarm time',
              style: t.labelLarge?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickCustom,
            icon: const Icon(Icons.access_time, size: 18),
            label: Text(at == null
                ? 'Not set'
                : DateFormat('EEE, MMM d, y · h:mm a').format(at)),
          ),
          const SizedBox(height: 4),
          Text('Changing this time replaces the selected preset.',
              style: t.bodySmall?.copyWith(color: AppColors.muted)),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Notifications · ${_allowed == null ? 'Checking…' : (_allowed! ? 'Allowed' : 'Off')}',
                    style:
                        t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text('CampusDay can send scheduled alerts. Manage '
                      'notification access in device Settings.',
                      style: t.bodySmall),
                  if (_allowed == false)
                    TextButton(
                      onPressed: _allow,
                      child: const Text('Allow notifications'),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: AppColors.primary.withAlpha(20),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (at == null) ...[
                    Text('No alarm',
                        style: t.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    const Text('You will not be reminded about this item.'),
                  ] else if (past) ...[
                    Text('That time has already passed',
                        style: t.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.error)),
                    const Text('Pick a later time to set an alarm.'),
                  ] else ...[
                    Text('Your alarm will ring at ${DateFormat.jm().format(at)}',
                        style: t.titleSmall
                            ?.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      '${DateFormat('EEEE, MMMM d').format(at)} · '
                      '${index == null ? 'Custom time' : _presets[index].$1}\n'
                      '${widget.args.title}. Works offline.',
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: (_busy || past) ? null : _apply,
            child: const Text('Apply reminder'),
          ),
        ],
      ),
    );
  }
}