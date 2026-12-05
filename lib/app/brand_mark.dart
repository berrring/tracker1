import 'package:material_ui/material_ui.dart';

import 'design_tokens.dart';

class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 38});
  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _Shield(context.colors.primary)),
    ),
  );
}

class _Shield extends CustomPainter {
  const _Shield(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final shield = Path()
      ..moveTo(50, 7)
      ..quadraticBezierTo(36, 18, 14, 24)
      ..lineTo(14, 45)
      ..quadraticBezierTo(14, 74, 50, 92)
      ..quadraticBezierTo(86, 74, 86, 45)
      ..lineTo(86, 24)
      ..quadraticBezierTo(64, 18, 50, 7)
      ..close();
    canvas.drawPath(
      shield,
      Paint()
        ..color = color
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke,
    );
    final dart = Path()
      ..moveTo(72, 29)
      ..lineTo(51, 73)
      ..lineTo(44, 53)
      ..lineTo(28, 47)
      ..close();
    canvas.drawPath(dart, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _Shield oldDelegate) =>
      color != oldDelegate.color;
}
