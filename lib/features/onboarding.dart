import 'package:material_ui/material_ui.dart';

import '../app/brand_mark.dart';
import '../app/design.dart';

enum AppMode { parent, child }

class Onboarding extends StatefulWidget {
  const Onboarding({
    super.key,
    required this.languageMenu,
    required this.onComplete,
  });

  final Widget languageMenu;
  final ValueChanged<AppMode> onComplete;

  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int page = 0;
  AppMode mode = AppMode.parent;

  void goBack() => setState(() => page--);

  @override
  Widget build(BuildContext context) {
    final s = context.strings;
    final choosing = page == 2;
    final title = switch (page) {
      0 => s.welcomeTitle,
      1 => s.zoneIntroTitle,
      _ => s.chooseMode,
    };
    final description = page == 0 ? s.welcomeBody : s.zoneIntroBody;
    return PopScope(
      canPop: page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && page > 0) goBack();
      },
      child: Scaffold(
        appBar: AppBar(
          centerTitle: false,
          leading: page == 0
              ? null
              : IconButton(
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: goBack,
                  icon: const Icon(Icons.arrow_back_rounded),
                ),
          title: const Row(
            children: [
              BrandMark(size: 30),
              SizedBox(width: 10),
              Flexible(
                child: Text('SafeTrack', overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
          actions: [
            widget.languageMenu,
            const SizedBox(width: SafeSpace.sm),
          ],
        ),
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, bounds) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 525),
                child: SingleChildScrollView(
                  key: ValueKey(page),
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (bounds.maxHeight - 40).clamp(
                        0,
                        double.infinity,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!choosing)
                          AspectRatio(
                            aspectRatio: 1.36,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(26),
                              child: CustomPaint(
                                painter: _OnboardingMap(zone: page == 1),
                              ),
                            ),
                          )
                        else
                          const Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: BrandMark(size: 64),
                          ),
                        const SizedBox(height: SafeSpace.xl),
                        Semantics(
                          header: true,
                          child: Text(title, style: context.type.displaySmall),
                        ),
                        const SizedBox(height: SafeSpace.md),
                        if (choosing)
                          RadioGroup<AppMode>(
                            groupValue: mode,
                            onChanged: (value) {
                              if (value != null) setState(() => mode = value);
                            },
                            child: Column(
                              children: [
                                Panel(
                                  padding: EdgeInsets.zero,
                                  child: RadioListTile<AppMode>(
                                    value: AppMode.parent,
                                    title: Text(s.parentMode),
                                    subtitle: Text(s.parentModeHint),
                                  ),
                                ),
                                const SizedBox(height: SafeSpace.sm),
                                Panel(
                                  padding: EdgeInsets.zero,
                                  child: RadioListTile<AppMode>(
                                    value: AppMode.child,
                                    title: Text(s.childMode),
                                    subtitle: Text(s.childModeHint),
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Text(
                            description,
                            style: context.type.bodyLarge?.copyWith(
                              color: muted,
                            ),
                          ),
                        const SizedBox(height: SafeSpace.xl),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var index = 0; index < 3; index++)
                              Container(
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 3,
                                ),
                                width: index == page ? 22 : 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: index == page ? primary : line,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: SafeSpace.lg),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(0, 54),
                          ),
                          onPressed: choosing
                              ? () async {
                                  final accepted = await showDialog<bool>(
                                    context: context,
                                    builder: (dialog) => AlertDialog(
                                      title: Text(
                                        mode == AppMode.parent
                                            ? s.parentMode
                                            : s.childMode,
                                      ),
                                      content: Text(s.roleLocked),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(dialog),
                                          child: Text(s.cancel),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(dialog, true),
                                          child: Text(s.getStarted),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (mounted && accepted == true) {
                                    widget.onComplete(mode);
                                  }
                                }
                              : () => setState(() => page++),
                          child: Text(choosing ? s.getStarted : s.next),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OnboardingMap extends CustomPainter {
  const _OnboardingMap({required this.zone});
  final bool zone;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.shortestSide;
    final paint = Paint();
    canvas.drawRect(Offset.zero & size, paint..color = const Color(0xff161e19));
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.22);
    final spacing = unit / 7;
    for (var i = -10; i <= 10; i++) {
      final start = i * spacing;
      paint
        ..color = i % 3 == 0 ? const Color(0xff34463a) : const Color(0xff28382e)
        ..strokeWidth = i % 3 == 0 ? 2.4 : 1.4;
      canvas.drawLine(Offset(start, -unit), Offset(start, unit), paint);
      canvas.drawLine(Offset(-unit, start), Offset(unit, start), paint);
    }
    final road = Path()
      ..moveTo(-unit, unit * .22)
      ..cubicTo(
        -unit * .2,
        unit * .5,
        unit * .12,
        -unit * .38,
        unit,
        -unit * .22,
      );
    canvas.drawPath(
      road,
      paint
        ..color = const Color(0xff4a5e4c)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    canvas.restore();
    final area = Rect.fromCenter(
      center: center,
      width: unit * .53,
      height: unit * .53,
    );
    if (zone) {
      canvas.drawRect(
        area,
        paint
          ..style = PaintingStyle.fill
          ..color = const Color(0x30c7f77c),
      );
      canvas.drawRect(
        area,
        paint
          ..style = PaintingStyle.stroke
          ..color = primary
          ..strokeWidth = 2,
      );
      for (final corner in [
        area.topLeft,
        area.topRight,
        area.bottomLeft,
        area.bottomRight,
      ]) {
        canvas.drawCircle(corner, 4, paint..style = PaintingStyle.fill);
      }
    } else {
      canvas.drawCircle(
        center,
        unit * .22,
        paint
          ..style = PaintingStyle.fill
          ..color = const Color(0x27c7f77c),
      );
      canvas.drawCircle(
        center,
        unit * .22,
        paint
          ..style = PaintingStyle.stroke
          ..color = const Color(0x92c7f77c)
          ..strokeWidth = 1.5,
      );
    }
    canvas.drawCircle(
      center,
      unit * .062,
      paint
        ..style = PaintingStyle.fill
        ..color = primary,
    );
    canvas.drawCircle(center, unit * .023, paint..color = onPrimary);
  }

  @override
  bool shouldRepaint(_OnboardingMap oldDelegate) => oldDelegate.zone != zone;
}
