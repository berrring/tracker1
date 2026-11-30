import 'package:material_ui/material_ui.dart';

import '../app/design.dart';

enum _Stop { home, school, sports }

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  int days = 7;
  int selectedDay = 0;

  // Fixed, fictional trips. Day 0 is the most recent day in the sample.
  static const trips = <List<_Stop>>[
    [_Stop.home, _Stop.school, _Stop.sports, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.sports, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.home],
    [_Stop.home, _Stop.sports, _Stop.home],
    [_Stop.home],
    [_Stop.home, _Stop.school, _Stop.sports, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.sports, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.home],
    [_Stop.home, _Stop.school, _Stop.home],
    [_Stop.home, _Stop.sports, _Stop.home],
    [_Stop.home],
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final day = trips[selectedDay];
    final visitDays = {
      for (final stop in _Stop.values)
        stop: trips.take(days).where((trip) => trip.contains(stop)).length,
    };
    final ranked = _Stop.values.toList()
      ..sort((a, b) => visitDays[b]!.compareTo(visitDays[a]!));
    String name(_Stop stop) => switch (stop) {
      _Stop.home => s.sampleHome,
      _Stop.school => s.sampleSchool,
      _Stop.sports => s.sampleSports,
    };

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
                    Expanded(child: Text(name(stop))),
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
                      child: Text(s.historyDay(index + 1)),
                    ),
                ],
              ),
              for (final (index, stop) in day.indexed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: primaryContainer,
                    foregroundColor: primary,
                    child: Text('${index + 1}'),
                  ),
                  title: Text(name(stop)),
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
      ],
    );
  }
}
