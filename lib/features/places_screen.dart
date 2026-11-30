import 'package:material_ui/material_ui.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';
import '../maps/map_model.dart';
import '../maps/tracker_map.dart';
import 'map_screen.dart';

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({
    super.key,
    required this.zone,
    required this.repo,
    required this.interactiveMaps,
    required this.onSave,
  });

  final SafeZone? zone;
  final MockTrackerRepository repo;
  final bool interactiveMaps;
  final ValueChanged<SafeZone?> onSave;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final saved = zone;
    final sample = repo.location;
    return PageList(
      children: [
        SectionHeading(s.safeZone, s.zoneEmpty),
        if (saved != null) ...[
          SizedBox(
            height: 290,
            child: TrackerMap(
              sample: sample,
              status: repo.status,
              zone: saved,
              cameraCenter: saved.center,
              interactive: interactiveMaps,
              illustration: DemoMap(
                sample: sample,
                status: repo.status,
                zone: saved,
                cameraCenter: saved.center,
              ),
            ),
          ),
          const SizedBox(height: SafeSpace.md),
          Panel(
            child: Metric(
              Icons.crop_square_rounded,
              [
                '${saved.sideMeters} × ${saved.sideMeters} ${s.metersUnit}',
                if (sample != null) locationTime(s, repo.status),
              ].join(' · '),
              zoneLabel(context, saved.positionOf(sample)),
            ),
          ),
          const SizedBox(height: SafeSpace.md),
          Text(s.zonePreviewNote),
          const SizedBox(height: SafeSpace.lg),
        ],
        FilledButton.icon(
          onPressed: () async {
            final updated = await Navigator.of(context).push<SafeZone>(
              MaterialPageRoute(
                builder: (_) => _ZoneEditor(
                  initialZone: saved,
                  sample: sample,
                  status: repo.status,
                  interactiveMaps: interactiveMaps,
                ),
              ),
            );
            if (context.mounted && updated != null) onSave(updated);
          },
          icon: Icon(saved == null ? Icons.add_rounded : Icons.edit_outlined),
          label: Text(saved == null ? s.addZone : s.editZone),
        ),
        if (saved != null)
          TextButton(
            onPressed: () => _delete(context),
            child: Text(s.deleteZone),
          ),
      ],
    );
  }

  Future<void> _delete(BuildContext context) async {
    final s = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.deleteZone),
        content: Text(s.deleteZonePrompt),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.deleteZone),
          ),
        ],
      ),
    );
    if (context.mounted && confirmed == true) onSave(null);
  }
}

class _ZoneEditor extends StatefulWidget {
  const _ZoneEditor({
    required this.initialZone,
    required this.sample,
    required this.status,
    required this.interactiveMaps,
  });

  final SafeZone? initialZone;
  final LocationSample? sample;
  final TrackerStatus status;
  final bool interactiveMaps;

  @override
  State<_ZoneEditor> createState() => _ZoneEditorState();
}

class _ZoneEditorState extends State<_ZoneEditor> {
  late MapPoint center =
      widget.initialZone?.center ?? MapPoint.demo(widget.sample);
  late int side = widget.initialZone?.sideMeters ?? SafeZone.defaultSide;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final zone = SafeZone(center: center, sideMeters: side);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialZone == null ? s.addZone : s.editZone),
      ),
      body: SafeArea(
        child: PageList(
          children: [
            SizedBox(
              height: 250,
              child: DemoMap(
                sample: widget.sample,
                status: widget.status,
                zone: zone,
                cameraCenter: center,
                showControls: false,
              ),
            ),
            const SizedBox(height: SafeSpace.md),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.zoneCenter, style: context.type.titleLarge),
                  Text(
                    '${center.latitude.toStringAsFixed(5)}, ${center.longitude.toStringAsFixed(5)}',
                  ),
                  const SizedBox(height: SafeSpace.md),
                  OutlinedButton.icon(
                    onPressed: chooseCenter,
                    icon: const Icon(Icons.map_outlined),
                    label: Text(s.chooseOnMap),
                  ),
                  if (widget.sample != null)
                    TextButton(
                      onPressed: () =>
                          setState(() => center = MapPoint.demo(widget.sample)),
                      child: Text(s.useLastPosition),
                    ),
                  const Divider(height: SafeSpace.xl),
                  Text(s.zoneSize, style: context.type.titleLarge),
                  Text('$side ${s.metersUnit}'),
                  Slider(
                    value: side.toDouble(),
                    min: SafeZone.minSide.toDouble(),
                    max: SafeZone.maxSide.toDouble(),
                    divisions: 18,
                    label: '$side ${s.metersUnit}',
                    semanticFormatterCallback: (value) =>
                        '${s.zoneSize}, ${value.round()} ${s.metersUnit}',
                    onChanged: (value) => setState(() => side = value.round()),
                  ),
                ],
              ),
            ),
            const SizedBox(height: SafeSpace.md),
            FilledButton(
              onPressed: () => Navigator.pop(context, zone),
              child: Text(s.saveZone),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> chooseCenter() async {
    final picked = await Navigator.of(context).push<MapPoint>(
      MaterialPageRoute(
        builder: (context) {
          final s = context.strings;
          var selected = false;
          void choose(MapPoint point) {
            if (selected || !context.mounted) return;
            selected = true;
            Navigator.pop(context, point);
          }

          return Scaffold(
            appBar: AppBar(title: Text(s.chooseOnMap)),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(SafeSpace.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.tapZoneCenter),
                    const SizedBox(height: SafeSpace.md),
                    Expanded(
                      child: TrackerMap(
                        sample: widget.sample,
                        status: widget.status,
                        cameraCenter: center,
                        onPick: choose,
                        interactive: widget.interactiveMaps,
                        illustration: DemoMap(
                          sample: widget.sample,
                          status: widget.status,
                          cameraCenter: center,
                          onPick: choose,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
    if (mounted && picked != null) setState(() => center = picked);
  }
}
