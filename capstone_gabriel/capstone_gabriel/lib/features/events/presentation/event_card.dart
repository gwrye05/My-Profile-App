import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/event_item.dart';

String formatWhen(DateTime local) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final diff = day.difference(today).inDays;
  final time = DateFormat.jm().format(local);
  if (diff == 0) return 'Today · $time';
  if (diff == 1) return 'Tomorrow · $time';
  return '${DateFormat('EEE, MMM d').format(local)} · $time';
}

class EventCard extends StatelessWidget {
  final EventItem item;
  final VoidCallback onTap;
  const EventCard({super.key, required this.item, required this.onTap});

  Color get _color {
    switch (item.type) {
      case EventType.appointment:
        return AppColors.appointment;
      case EventType.event:
        return AppColors.event;
      case EventType.deadline:
        return AppColors.deadline;
    }
  }

  String get _label {
    switch (item.type) {
      case EventType.appointment:
        return 'Appointment';
      case EventType.event:
        return 'Event';
      case EventType.deadline:
        return 'Deadline';
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: _color),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '$_label · ${formatWhen(item.timeInfo.toLocal())}',
                              style: t.labelMedium?.copyWith(
                                color: _color,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (item.reminderAt != null)
                            Icon(Icons.alarm, size: 16, color: _color),
                        ],
                      ),
                      Text(
                        item.title,
                        style: t.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (item.location.isNotEmpty)
                        Text(
                          item.location,
                          style: t.bodySmall?.copyWith(color: AppColors.muted),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
