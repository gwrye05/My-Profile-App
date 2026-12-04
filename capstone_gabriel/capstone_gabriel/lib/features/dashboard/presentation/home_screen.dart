import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../events/domain/event_item.dart';
import '../../events/presentation/event_card.dart';
import '../../events/presentation/event_providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final events = ref.watch(eventsProvider);
    return AppScaffold(
      title: 'Schedule & save',
      actions: [
        IconButton(
          tooltip: 'Add',
          icon: const Icon(Icons.add),
          onPressed: () => context.push('/event/new'),
        ),
      ],
      body: events.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Could not load events.\n$e', textAlign: TextAlign.center),
          ),
        ),
        data: (items) => _TodayList(items: items),
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _TodayList extends ConsumerWidget {
  final List<EventItem> items;
  const _TodayList({required this.items});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = Theme.of(context).textTheme;
    final now = DateTime.now();
    final tomorrow = now.add(const Duration(days: 1));
    final startOfToday = DateTime(now.year, now.month, now.day);

    final plansToday = items
        .where((e) =>
            e.type != EventType.deadline && _sameDay(e.timeInfo.toLocal(), now))
        .length;
    final deadlinesTomorrow = items
        .where((e) =>
            e.type == EventType.deadline &&
            _sameDay(e.timeInfo.toLocal(), tomorrow))
        .length;
    final upcoming = items
        .where((e) => !e.timeInfo.toLocal().isBefore(startOfToday))
        .take(10)
        .toList();

    final pending = items.where((e) => e.syncStatus != SyncStatus.synced).length;
    final last = ref.watch(lastSyncProvider);

    return RefreshIndicator(
      onRefresh: () => ref.read(eventsProvider.notifier).refresh(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(DateFormat('EEEE, MMMM d').format(now),
                      style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text('$plansToday ${plansToday == 1 ? 'plan' : 'plans'} today · '
                      '$deadlinesTomorrow ${deadlinesTomorrow == 1 ? 'deadline' : 'deadlines'} tomorrow'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Up next',
              style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (upcoming.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('Nothing coming up. Tap + to add an appointment, event, or deadline.'),
              ),
            ),
          for (final e in upcoming) ...[
            EventCard(item: e, onTap: () => context.push('/event/${e.eventId}')),
            const SizedBox(height: 10),
          ],
          const SizedBox(height: 6),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    pending == 0
                        ? 'Device + cloud · Up to date'
                        : 'Device + cloud · $pending waiting to sync',
                    style: t.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text('${items.length} items on this device · Last sync '
                      '${last == null ? 'not yet' : DateFormat.jm().format(last)}'),
                  TextButton(
                    onPressed: () => context.go('/settings'),
                    child: const Text('Manage storage & sync'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}