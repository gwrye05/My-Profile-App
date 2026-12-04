import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../domain/event_item.dart';
import 'event_card.dart';
import 'event_providers.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = DateTime.now();

  static Color _dotColor(EventType t) {
    switch (t) {
      case EventType.appointment:
        return AppColors.appointment;
      case EventType.event:
        return AppColors.event;
      case EventType.deadline:
        return AppColors.deadline;
    }
  }

  List<EventItem> _eventsOn(List<EventItem> all, DateTime day) =>
      all.where((e) => isSameDay(e.timeInfo.toLocal(), day)).toList();

  @override
  Widget build(BuildContext context) {
    final all = ref.watch(eventsProvider).valueOrNull ?? const <EventItem>[];
    final dayItems = _eventsOn(all, _selected);
    final t = Theme.of(context).textTheme;

    return AppScaffold(
      title: 'Calendar',
      actions: [
        IconButton(
          tooltip: 'Add',
          icon: const Icon(Icons.add),
          onPressed: () => context.push(
              '/event/new?date=${DateFormat('yyyy-MM-dd').format(_selected)}'),
        ),
      ],
      body: Column(
        children: [
          TableCalendar<EventItem>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2100, 12, 31),
            focusedDay: _focused,
            calendarFormat: CalendarFormat.week, // weekly display
            availableCalendarFormats: const {CalendarFormat.week: 'Week'},
            startingDayOfWeek: StartingDayOfWeek.sunday,
            rowHeight: 52,
            selectedDayPredicate: (d) => isSameDay(d, _selected),
            eventLoader: (d) => _eventsOn(all, d),
            onDaySelected: (sel, foc) => setState(() {
              _selected = sel;
              _focused = foc;
            }),
            onPageChanged: (foc) => _focused = foc,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
            ),
            calendarStyle: CalendarStyle(
              selectedDecoration: const BoxDecoration(
                  color: AppColors.primary, shape: BoxShape.circle),
              todayDecoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(50),
                  shape: BoxShape.circle),
              todayTextStyle: const TextStyle(
                  color: AppColors.text, fontWeight: FontWeight.w700),
            ),
            calendarBuilders: CalendarBuilders<EventItem>(
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return null;
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final e in events.take(3))
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                            color: _dotColor(e.type), shape: BoxShape.circle),
                      ),
                  ],
                );
              },
            ),
          ),
          const Divider(height: 24),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(DateFormat('EEEE, MMM d').format(_selected),
                style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: dayItems.isEmpty
                ? const Center(child: Text('Nothing scheduled for this day.'))
                : ListView.separated(
                    padding: const EdgeInsets.only(bottom: 16),
                    itemCount: dayItems.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => EventCard(
                      item: dayItems[i],
                      onTap: () =>
                          context.push('/event/${dayItems[i].eventId}'),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}