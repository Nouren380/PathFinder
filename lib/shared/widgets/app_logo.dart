import 'package:flutter/material.dart';

import '../app_colors.dart';

// The PathFinder logo: a purple flag, a winding road and an arrow,
// with the name next to it.
class AppLogo extends StatelessWidget {
  final double size;
  final bool showName;

  const AppLogo({super.key, this.size = 34, this.showName = true});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        LogoMark(size: size),
        if (showName) const SizedBox(width: 8),
        if (showName)
          const Text(
            'PathFinder',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
      ],
    );
  }
}

// Only the drawing of the logo.
class LogoMark extends StatelessWidget {
  final double size;

  const LogoMark({super.key, this.size = 34});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _LogoPainter(
          roadColor: isDark ? Colors.white : const Color(0xFF0B1B3A),
        ),
      ),
    );
  }
}

class _LogoPainter extends CustomPainter {
  final Color roadColor;

  _LogoPainter({required this.roadColor});

  @override
  void paint(Canvas canvas, Size size) {
    // The drawing is made on a 700 x 700 board, then scaled to the size.
    final scale = size.width / 700;
    canvas.scale(scale);
    canvas.translate(-140, -130);

    // 1. The flag (app purple)
    final flag = Paint()..color = AppColors.primary;
    canvas.drawRRect(
      RRect.fromLTRBR(228, 148, 432, 305, const Radius.circular(24)),
      flag,
    );
    canvas.drawRect(const Rect.fromLTRB(228, 280, 272, 352), flag);
    canvas.drawRRect(
      RRect.fromLTRBAndCorners(148, 398, 352, 490,
          bottomLeft: const Radius.circular(36),
          bottomRight: const Radius.circular(36)),
      flag,
    );

    // 2. The winding road
    final road = Paint()
      ..color = roadColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 46
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(422, 376)
      ..lineTo(680, 376)
      ..arcToPoint(const Offset(680, 552),
          radius: const Radius.circular(88), clockwise: true)
      ..lineTo(375, 552)
      ..arcToPoint(const Offset(375, 718),
          radius: const Radius.circular(83), clockwise: false)
      ..lineTo(555, 718);
    canvas.drawPath(path, road);

    // 3. The arrow at the end of the road
    final arrow = Path()
      ..moveTo(640, 652)
      ..lineTo(805, 702)
      ..lineTo(738, 730)
      ..lineTo(704, 800)
      ..close();
    canvas.drawPath(arrow, road..strokeWidth = 40);
  }

  @override
  bool shouldRepaint(covariant _LogoPainter oldDelegate) =>
      oldDelegate.roadColor != roadColor;
}
