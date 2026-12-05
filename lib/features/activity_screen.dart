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
    final day = trips[selectedDay];
    final start = date(days - 1);
    final events = widget.repo.events.where(
      (event) => !event.at.isBefore(start),
    );
    final visitDays = {
      for (final stop in SampleStop.values)
        stop: trips
            .where((trip) => trip.any((visit) => visit.$1 == stop))
            .length,
    };
    final ranked = SampleStop.values.toList()
      ..sort((a, b) => visitDays[b]!.compareTo(visitDays[a]!));
    return PageList(
      children: [
        SectionHeading(s.sampleActivity, s.sampleActivityHint),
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
        const SizedBox(height: SafeSpace.xl),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.recurringPlaces, style: context.type.titleLarge),
              const SizedBox(height: SafeSpace.lg),
              for (final stop in ranked) ...[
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
                const SizedBox(height: SafeSpace.md),
              ],
            ],
          ),
        ),
        const SizedBox(height: SafeSpace.xl),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.placesVisited, style: context.type.titleLarge),
              DropdownButton<int>(
                value: selectedDay,
                onChanged: (value) {
                  if (value != null) setState(() => selectedDay = value);
                },
                items: [
                  for (var index = 0; index < days; index++)
                    DropdownMenuItem(
                      value: index,
                      child: Text(
                        MaterialLocalizations.of(context)
                            .formatShortDate(date(index)),
                      ),
                    ),
                ],
              ),
              if (day.isEmpty) Text(s.sampleNoVisits),
              for (final (index, (stop, at)) in day.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: primaryContainer,
                    foregroundColor: primary,
                    child: Text('${index + 1}'),
                  ),
                  title: Text(sampleStopTitle(s, stop)),
                  subtitle: Text(sampleTime(context, at)),
                  trailing: Icon(
                    index == day.length - 1
                        ? Icons.flag_outlined
                        : Icons.south_rounded,
                    color: muted,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: SafeSpace.xl),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(s.sampleEventHistory, style: context.type.titleLarge),
              if (events.isEmpty) Text(s.sampleNoEvents),
              for (final event in events)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.notifications_outlined),
                  title: Text(trackerEventTitle(s, event.kind)),
                  subtitle: Text(sampleTime(context, event.at)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
