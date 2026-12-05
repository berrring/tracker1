import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app/design.dart';
import '../data/mock_tracker_repository.dart';
import '../maps/map_model.dart';
import '../maps/tracker_map.dart';
import 'map_screen.dart';

class PlacesScreen extends StatelessWidget {
  const PlacesScreen({
    super.key,
    required this.places,
    required this.repo,
    required this.interactiveMaps,
    required this.onSave,
  });

  final List<SavedPlace> places;
  final MockTrackerRepository repo;
  final bool interactiveMaps;
  final ValueChanged<List<SavedPlace>> onSave;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return PageList(
      children: [
        SectionHeading(s.savedPlaces, ''),
        if (places.isEmpty) ...[
          const SizedBox(height: SafeSpace.lg),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.crop_square_rounded,
                  color: context.colors.primary,
                  size: 28,
                ),
                const SizedBox(height: SafeSpace.md),
                Text(s.placesEmptyTitle, style: context.type.titleLarge),
                const SizedBox(height: SafeSpace.sm),
                Text(s.placesEmptyHint),
              ],
            ),
          ),
          const SizedBox(height: SafeSpace.lg),
        ],
        FilledButton.icon(
          onPressed: () => editPlace(context),
          icon: const Icon(Icons.add_rounded),
          label: Text(s.addZone),
        ),
        const SizedBox(height: SafeSpace.xl),
        for (final place in places) ...[
          _PlaceRow(
            place: place,
            position: place.zone.positionOf(repo.location),
            edit: () => editPlace(context, place),
            remove: () => deletePlace(context, place),
          ),
          const SizedBox(height: SafeSpace.sm),
        ],
        if (places.isNotEmpty) ...[
          const SizedBox(height: SafeSpace.md),
          SizedBox(
            height: 166,
            child: TrackerMap(
              sample: repo.location,
              status: repo.status,
              zone: places.first.zone,
              additionalZones: [for (final place in places.skip(1)) place.zone],
              cameraCenter: places.first.zone.center,
              interactive: interactiveMaps,
              compact: true,
              illustration: DemoMap(
                sample: repo.location,
                status: repo.status,
                zone: places.first.zone,
                additionalZones: [
                  for (final place in places.skip(1)) place.zone,
                ],
                cameraCenter: places.first.zone.center,
                showControls: false,
              ),
            ),
          ),
          const SizedBox(height: SafeSpace.md),
          Text(s.zonePreviewNote, style: context.type.bodySmall),
        ],
      ],
    );
  }

  Future<void> editPlace(BuildContext context, [SavedPlace? place]) async {
    final updated = await Navigator.of(context).push<SavedPlace>(
      MaterialPageRoute(
        builder: (_) => _ZoneEditor(
          initialPlace: place,
          sample: repo.location,
          status: repo.status,
          interactiveMaps: interactiveMaps,
        ),
      ),
    );
    if (!context.mounted || updated == null) return;
    onSave([
      for (final item in places) item.id == updated.id ? updated : item,
      if (place == null) updated,
    ]);
  }

  Future<void> deletePlace(BuildContext context, SavedPlace place) async {
    final s = context.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text(s.deleteZone),
        content: Text(
          s.removePlaceDetail(place.name.isEmpty ? s.safeZone : place.name),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            style: FilledButton.styleFrom(
              backgroundColor: context.colors.danger,
              foregroundColor: context.colors.background,
            ),
            child: Text(s.deleteZone),
          ),
        ],
      ),
    );
    if (context.mounted && confirmed == true) {
      onSave(places.where((item) => item.id != place.id).toList());
    }
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({
    required this.place,
    required this.position,
    required this.edit,
    required this.remove,
  });
  final SavedPlace place;
  final ZonePosition position;
  final VoidCallback edit;
  final VoidCallback remove;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final color = switch (position) {
      ZonePosition.inside => context.colors.success,
      ZonePosition.boundary || ZonePosition.outside => context.colors.warning,
      ZonePosition.unknown => context.colors.offline,
    };
    return Panel(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: .14),
          foregroundColor: color,
          child: const Icon(Icons.place_outlined, size: 20),
        ),
        title: Text(place.name.isEmpty ? s.safeZone : place.name),
        subtitle: Text(
          '${zoneLabel(context, position)} · ${place.zone.sideMeters} ${s.metersUnit}',
          style: context.type.bodySmall?.copyWith(color: color),
        ),
        onTap: edit,
        trailing: PopupMenuButton<bool>(
          tooltip: s.placeActions,
          onSelected: (editing) => editing ? edit() : remove(),
          itemBuilder: (_) => [
            PopupMenuItem(value: true, child: Text(s.editZone)),
            PopupMenuItem(value: false, child: Text(s.deleteZone)),
          ],
        ),
      ),
    );
  }
}

class _ZoneEditor extends StatefulWidget {
  const _ZoneEditor({
    required this.initialPlace,
    required this.sample,
    required this.status,
    required this.interactiveMaps,
  });

  final SavedPlace? initialPlace;
  final LocationSample? sample;
  final TrackerStatus status;
  final bool interactiveMaps;

  @override
  State<_ZoneEditor> createState() => _ZoneEditorState();
}

class _ZoneEditorState extends State<_ZoneEditor> {
  late MapPoint center =
      widget.initialPlace?.zone.center ?? MapPoint.demo(widget.sample);
  late int side = widget.initialPlace?.zone.sideMeters ?? SafeZone.defaultSide;

  late final name = TextEditingController(text: widget.initialPlace?.name);
  late bool centerSelected = widget.initialPlace != null;

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final zone = SafeZone(center: center, sideMeters: side);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.initialPlace == null ? s.addZone : s.editZone),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(SafeSpace.lg),
          child: FilledButton(
            onPressed: !centerSelected
                ? null
                : () {
                    final title = name.text.trim();
                    if (title.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(s.placeNameRequired)),
                      );
                      return;
                    }
                    HapticFeedback.selectionClick();
                    Navigator.pop(
                      context,
                      SavedPlace(
                        id:
                            widget.initialPlace?.id ??
                            DateTime.now().microsecondsSinceEpoch.toString(),
                        name: title,
                        zone: zone,
                      ),
                    );
                  },
            child: Text(s.saveZone),
          ),
        ),
      ),
      body: SafeArea(
        child: PageList(
          children: [
            TextField(
              controller: name,
              maxLength: 48,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: s.placeName,
                hintText: s.placeExample,
              ),
            ),
            const SizedBox(height: SafeSpace.md),
            SizedBox(
              height: 220,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(SafeRadius.map),
                child: DemoMap(
                  sample: widget.sample,
                  status: widget.status,
                  zone: centerSelected ? zone : null,
                  cameraCenter: center,
                  showControls: false,
                ),
              ),
            ),
            const SizedBox(height: SafeSpace.md),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s.zoneCenter, style: context.type.titleLarge),
                  Text(
                    centerSelected
                        ? '${center.latitude.toStringAsFixed(5)}, ${center.longitude.toStringAsFixed(5)}'
                        : s.chooseOnMap,
                  ),
                  const SizedBox(height: SafeSpace.md),
                  OutlinedButton.icon(
                    onPressed: chooseCenter,
                    icon: const Icon(Icons.map_outlined),
                    label: Text(s.chooseOnMap),
                  ),
                  if (widget.sample != null)
                    TextButton(
                      onPressed: () => setState(() {
                        center = MapPoint.demo(widget.sample);
                        centerSelected = true;
                      }),
                      child: Text(s.useLastPosition),
                    ),
                  const Divider(height: SafeSpace.xl),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.zoneSize,
                          style: context.type.titleMedium,
                        ),
                      ),
                      Text(
                        '$side ${s.metersUnit}',
                        style: context.type.titleMedium?.copyWith(
                          color: context.colors.primary,
                        ),
                      ),
                    ],
                  ),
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${SafeZone.minSide} ${s.metersUnit}',
                        style: context.type.bodySmall,
                      ),
                      Text(
                        '${SafeZone.maxSide} ${s.metersUnit}',
                        style: context.type.bodySmall,
                      ),
                    ],
                  ),
                ],
              ),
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
    if (mounted && picked != null) {
      setState(() {
        center = picked;
        centerSelected = true;
      });
    }
  }
}
