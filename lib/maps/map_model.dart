import 'package:material_ui/material_ui.dart';

import '../app/design.dart';
export '../data/safe_zone.dart';

class MapActions {
  const MapActions({required this.zoom, required this.recenter});
  final ValueChanged<int> zoom;
  final VoidCallback recenter;
}

class MapControls extends StatelessWidget {
  const MapControls({
    super.key,
    required this.actions,
    required this.hasTracker,
  });
  final MapActions actions;
  final bool hasTracker;

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    return Material(
      color: context.colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(SafeRadius.control),
        side: BorderSide(color: context.colors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: s.mapZoomIn,
            onPressed: () => actions.zoom(1),
            icon: const Icon(Icons.add),
          ),
          IconButton(
            tooltip: s.mapZoomOut,
            onPressed: () => actions.zoom(-1),
            icon: const Icon(Icons.remove),
          ),
          if (hasTracker)
            IconButton(
              tooltip: s.recenter,
              onPressed: actions.recenter,
              icon: const Icon(SafeIcons.center),
            ),
        ],
      ),
    );
  }
}
