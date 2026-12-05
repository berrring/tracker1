import 'package:material_ui/material_ui.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key, required this.repo});
  final MockTrackerRepository repo;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  int days = 7;
  int selectedDay = 0;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final now = widget.repo.now.toLocal();
    DateTime date(int index) => DateTime(now.year, now.month, now.day - index);
    final trips = [
      for (var index = 0; index < days; index++)
        widget.repo.visitsOn(date(index)),
    ];
    final selectedDate = date(selectedDay);
    final end = DateTime(
      selectedDate.year,
      selectedDate.month,
      selectedDate.day + 1,
    );
    final entries = [
      for (final (stop, at) in trips[selectedDay])
        (
          at: at,
          title: sampleStopTitle(s, stop),
          detail: s.timelineVisit,
          icon: Icons.place_outlined,
          color: context.colors.primary,
        ),
      for (final event in widget.repo.events)
        if (!event.at.isBefore(selectedDate) && event.at.isBefore(end))
          (
            at: event.at,
            title: trackerEventTitle(s, event.kind),
            detail: switch (event.kind) {
              TrackerEventKind.sosAcknowledged ||
              TrackerEventKind.sosUnconfirmed => s.timelineEventSos,
              _ => s.timelineWarning,
            },
            icon: trackerEventIcon(event.kind),
            color: trackerEventColor(context, event.kind),
          ),
    ]..sort((a, b) => b.at.compareTo(a.at));
    final visitDays = {
      for (final stop in SampleStop.values)
        stop: trips
            .where((trip) => trip.any((visit) => visit.$1 == stop))
            .length,
    };
    final ranked = SampleStop.values.toList()
      ..sort((a, b) => visitDays[b]!.compareTo(visitDays[a]!));
    final material = MaterialLocalizations.of(context);
    return PageList(
      storageKey: const PageStorageKey('activity'),
      children: [
        SectionHeading(s.dailyTimeline, s.timelineDemoHint),
        DropdownButtonFormField<int>(
          key: ValueKey((days, selectedDay)),
          initialValue: selectedDay,
          isExpanded: true,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
            labelText: s.activityDate,
          ),
          onChanged: (value) {
            if (value != null) setState(() => selectedDay = value);
          },
          items: [
            for (var index = 0; index < days; index++)
              DropdownMenuItem(
                value: index,
                child: Text(
                  index == 0 ? s.today : material.formatFullDate(date(index)),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
        ),
        const SizedBox(height: SafeSpace.lg),
        if (entries.isEmpty)
          Panel(child: Text(s.timelineEmpty))
        else
          for (final entry in entries)
            Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: entry.color.withValues(alpha: .13),
                    foregroundColor: entry.color,
                    child: Icon(entry.icon, size: 19),
                  ),
                  title: Text(entry.title),
                  subtitle: Text(
                    '${entry.detail} · ${sampleClock(context, entry.at)}',
                  ),
                ),
                const Divider(height: 1),
              ],
            ),
        const SizedBox(height: SafeSpace.xxl),
        SectionHeading(s.recurringPlaces, ''),
        Wrap(
          children: [
            SegmentedButton<int>(
              segments: [
                ButtonSegment(value: 7, label: Text(s.sevenDays)),
                ButtonSegment(value: 14, label: Text(s.fourteenDays)),
              ],
              selected: {days},
              onSelectionChanged: (value) => setState(() {
                days = value.single;
                if (selectedDay >= days) selectedDay = 0;
              }),
            ),
          ],
        ),
        const SizedBox(height: SafeSpace.lg),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, stop) in ranked.indexed) ...[
                if (index != 0) const SizedBox(height: SafeSpace.lg),
                Row(
                  children: [
                    Expanded(child: Text(sampleStopTitle(s, stop))),
                    Text('${visitDays[stop]} / $days'),
                  ],
                ),
                const SizedBox(height: SafeSpace.sm),
                LinearProgressIndicator(
                  value: visitDays[stop]! / days,
                  borderRadius: BorderRadius.circular(8),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
