import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_palette.dart';

/// Original geometric character silhouettes inspired by hand-drawn editorial
/// mood stickers. No brand marks or emojis are used.
enum CharacterKind {
  happyCircle,
  joyfulClover,
  calmSquircle,
  energizedCrown,
  curiousArch,
  focusedTriangle,
}

/// Maps each existing spec tag to a consistent geometric character.
CharacterKind characterForTag(String? tag) {
  return switch (tag) {
    'Health' => CharacterKind.happyCircle,
    'Career' => CharacterKind.focusedTriangle,
    'Study' => CharacterKind.curiousArch,
    'Personal' => CharacterKind.joyfulClover,
    'Business' => CharacterKind.energizedCrown,
    'Thoughts' => CharacterKind.calmSquircle,
    _ => CharacterKind.happyCircle,
  };
}

/// Maps each character to its default signature brand colour.
Color defaultColorForCharacter(CharacterKind kind) {
  return switch (kind) {
    CharacterKind.happyCircle => AppPalette.lime,
    CharacterKind.joyfulClover => AppPalette.pink,
    CharacterKind.calmSquircle => AppPalette.lavender,
    CharacterKind.energizedCrown => AppPalette.yellow,
    CharacterKind.curiousArch => AppPalette.skyBlue,
    CharacterKind.focusedTriangle => AppPalette.coral,
  };
}

/// Reusable expressive geometric character rendered cleanly with [CustomPainter].
class MoodCharacter extends StatelessWidget {
  const MoodCharacter({
    super.key,
    required this.kind,
    this.size = 64,
    this.color,
    this.inkColor = AppPalette.charcoal,
    this.tilt = 0,
  });

  final CharacterKind kind;
  final double size;
  final Color? color;
  final Color inkColor;

  /// Optional rotation in radians for playful sticker feel.
  final double tilt;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? defaultColorForCharacter(kind);
    final child = SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _MoodCharacterPainter(
          kind: kind,
          fillColor: fill,
          inkColor: inkColor,
        ),
      ),
    );
    if (tilt == 0) return child;
    return Transform.rotate(angle: tilt, child: child);
  }
}

class _MoodCharacterPainter extends CustomPainter {
  const _MoodCharacterPainter({
    required this.kind,
    required this.fillColor,
    required this.inkColor,
  });

  final CharacterKind kind;
  final Color fillColor;
  final Color inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final fillPaint = Paint()
      ..color = fillColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final strokeWidth = math.max(1.8, w * 0.055);
    final inkPaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final dotPaint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    switch (kind) {
      case CharacterKind.happyCircle:
        canvas.drawCircle(Offset(w * 0.5, h * 0.5), w * 0.46, fillPaint);
        _drawClosedHappyEyes(canvas, w, h, inkPaint, yFactor: 0.42);
        _drawWideSmile(canvas, w, h, inkPaint, yFactor: 0.52, depth: 0.16);

      case CharacterKind.joyfulClover:
        final r = w * 0.27;
        final c = w * 0.5;
        final offset = w * 0.19;
        canvas.drawCircle(Offset(c - offset, c - offset), r, fillPaint);
        canvas.drawCircle(Offset(c + offset, c - offset), r, fillPaint);
        canvas.drawCircle(Offset(c - offset, c + offset), r, fillPaint);
        canvas.drawCircle(Offset(c + offset, c + offset), r, fillPaint);
        canvas.drawCircle(Offset(c, c), w * 0.26, fillPaint);
        _drawClosedHappyEyes(canvas, w, h, inkPaint, yFactor: 0.42, spread: 0.12);
        _drawWideSmile(canvas, w, h, inkPaint, yFactor: 0.53, depth: 0.15);

      case CharacterKind.calmSquircle:
        final rectTop = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.1, h * 0.1, w * 0.8, h * 0.46),
          Radius.circular(w * 0.22),
        );
        final rectBot = RRect.fromRectAndRadius(
          Rect.fromLTWH(w * 0.1, h * 0.44, w * 0.8, h * 0.46),
          Radius.circular(w * 0.22),
        );
        canvas.drawRRect(rectTop, fillPaint);
        canvas.drawRRect(rectBot, fillPaint);
        // Gentle closed eyes + calm smile
        _drawClosedHappyEyes(canvas, w, h, inkPaint, yFactor: 0.43, spread: 0.13);
        final smile = Path()
          ..moveTo(w * 0.34, h * 0.56)
          ..quadraticBezierTo(w * 0.5, h * 0.68, w * 0.66, h * 0.56);
        canvas.drawPath(smile, inkPaint);

      case CharacterKind.energizedCrown:
        // Soft dome bottom + 3 playful scalloped bumps on top
        final body = Path()
          ..moveTo(w * 0.12, h * 0.32)
          ..quadraticBezierTo(w * 0.12, h * 0.9, w * 0.5, h * 0.9)
          ..quadraticBezierTo(w * 0.88, h * 0.9, w * 0.88, h * 0.32)
          ..quadraticBezierTo(w * 0.88, h * 0.14, w * 0.74, h * 0.18)
          ..quadraticBezierTo(w * 0.64, h * 0.21, w * 0.61, h * 0.16)
          ..quadraticBezierTo(w * 0.5, h * 0.04, w * 0.39, h * 0.16)
          ..quadraticBezierTo(w * 0.36, h * 0.21, w * 0.26, h * 0.18)
          ..quadraticBezierTo(w * 0.12, h * 0.14, w * 0.12, h * 0.32)
          ..close();
        canvas.drawPath(body, fillPaint);
        // Cheerful wink + dot eye + happy mouth
        canvas.drawCircle(Offset(w * 0.36, h * 0.48), w * 0.045, dotPaint);
        final wink = Path()
          ..moveTo(w * 0.56, h * 0.48)
          ..quadraticBezierTo(w * 0.64, h * 0.41, w * 0.71, h * 0.48);
        canvas.drawPath(wink, inkPaint);
        _drawWideSmile(canvas, w, h, inkPaint, yFactor: 0.58, depth: 0.13);

      case CharacterKind.curiousArch:
        final arch = RRect.fromRectAndCorners(
          Rect.fromLTWH(w * 0.12, h * 0.1, w * 0.76, h * 0.8),
          topLeft: Radius.circular(w * 0.42),
          topRight: Radius.circular(w * 0.42),
          bottomLeft: Radius.circular(w * 0.18),
          bottomRight: Radius.circular(w * 0.18),
        );
        canvas.drawRRect(arch, fillPaint);
        // Expressive oval eyes looking gently upward/right
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.39, h * 0.48),
            width: w * 0.21,
            height: h * 0.24,
          ),
          whitePaint,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * 0.61, h * 0.48),
            width: w * 0.21,
            height: h * 0.24,
          ),
          whitePaint,
        );
        canvas.drawCircle(Offset(w * 0.42, h * 0.44), w * 0.055, dotPaint);
        canvas.drawCircle(Offset(w * 0.64, h * 0.44), w * 0.055, dotPaint);
        final mouth = Path()
          ..moveTo(w * 0.42, h * 0.69)
          ..quadraticBezierTo(w * 0.5, h * 0.75, w * 0.58, h * 0.69);
        canvas.drawPath(mouth, inkPaint);

      case CharacterKind.focusedTriangle:
        final tri = Path()
          ..moveTo(w * 0.5, h * 0.09)
          ..lineTo(w * 0.91, h * 0.84)
          ..lineTo(w * 0.09, h * 0.84)
          ..close();
        // Rounded triangle via thick fill stroke + inner fill
        final triRound = Paint()
          ..color = fillColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 0.14
          ..strokeJoin = StrokeJoin.round
          ..isAntiAlias = true;
        canvas.drawPath(tri, triRound);
        canvas.drawPath(tri, fillPaint);
        // Playful determined "> <" eyes + tiny smile
        final leftEye = Path()
          ..moveTo(w * 0.31, h * 0.49)
          ..lineTo(w * 0.42, h * 0.54)
          ..lineTo(w * 0.31, h * 0.59);
        final rightEye = Path()
          ..moveTo(w * 0.69, h * 0.49)
          ..lineTo(w * 0.58, h * 0.54)
          ..lineTo(w * 0.69, h * 0.59);
        canvas.drawPath(leftEye, inkPaint);
        canvas.drawPath(rightEye, inkPaint);
        canvas.drawLine(
          Offset(w * 0.43, h * 0.69),
          Offset(w * 0.57, h * 0.69),
          inkPaint,
        );
    }
  }

  void _drawClosedHappyEyes(
    Canvas canvas,
    double w,
    double h,
    Paint inkPaint, {
    required double yFactor,
    double spread = 0.14,
  }) {
    final eyeW = w * 0.14;
    final leftX = w * (0.5 - spread);
    final rightX = w * (0.5 + spread);
    final y = h * yFactor;

    final left = Path()
      ..moveTo(leftX - eyeW * 0.5, y)
      ..quadraticBezierTo(leftX, y + h * 0.09, leftX + eyeW * 0.5, y);
    final right = Path()
      ..moveTo(rightX - eyeW * 0.5, y)
      ..quadraticBezierTo(rightX, y + h * 0.09, rightX + eyeW * 0.5, y);

    canvas.drawPath(left, inkPaint);
    canvas.drawPath(right, inkPaint);
  }

  void _drawWideSmile(
    Canvas canvas,
    double w,
    double h,
    Paint inkPaint, {
    required double yFactor,
    required double depth,
  }) {
    final y = h * yFactor;
    final smile = Path()
      ..moveTo(w * 0.28, y)
      ..quadraticBezierTo(w * 0.5, y + h * depth, w * 0.72, y);
    canvas.drawPath(smile, inkPaint);
  }

  @override
  bool shouldRepaint(covariant _MoodCharacterPainter oldDelegate) {
    return oldDelegate.kind != kind ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.inkColor != inkColor;
  }
}

/// Oversized peeking smile face used on summary/hero cards.
class PeekingFace extends StatelessWidget {
  const PeekingFace({
    super.key,
    this.width = 96,
    this.height = 68,
    this.inkColor = AppPalette.charcoal,
  });

  final double width;
  final double height;
  final Color inkColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _PeekingFacePainter(inkColor: inkColor),
      ),
    );
  }
}

class _PeekingFacePainter extends CustomPainter {
  const _PeekingFacePainter({required this.inkColor});

  final Color inkColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final paint = Paint()
      ..color = inkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(3.6, w * 0.055)
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    final leftEye = Path()
      ..moveTo(w * 0.08, h * 0.34)
      ..quadraticBezierTo(w * 0.24, h * 0.54, w * 0.4, h * 0.34);
    final rightEye = Path()
      ..moveTo(w * 0.58, h * 0.34)
      ..quadraticBezierTo(w * 0.74, h * 0.54, w * 0.9, h * 0.34);
    final smile = Path()
      ..moveTo(w * 0.14, h * 0.66)
      ..quadraticBezierTo(w * 0.5, h * 0.98, w * 0.88, h * 0.66);

    canvas.drawPath(leftEye, paint);
    canvas.drawPath(rightEye, paint);
    canvas.drawPath(smile, paint);
  }

  @override
  bool shouldRepaint(covariant _PeekingFacePainter oldDelegate) =>
      oldDelegate.inkColor != inkColor;
}

/// Hand-drawn 4-point sparkle doodle accent.
class SparkleDoodle extends StatelessWidget {
  const SparkleDoodle({
    super.key,
    this.size = 24,
    this.color,
  });

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final stroke = color ?? AppColors.of(context).ink;
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SparklePainter(color: stroke),
      ),
    );
  }
}

class _SparklePainter extends CustomPainter {
  const _SparklePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w * 0.5, h * 0.5);
    final path = Path()
      ..moveTo(c.dx, h * 0.06)
      ..quadraticBezierTo(c.dx, c.dy, w * 0.94, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, h * 0.94)
      ..quadraticBezierTo(c.dx, c.dy, w * 0.06, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, h * 0.06)
      ..close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.4, w * 0.085)
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklePainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Hand-drawn sunburst asterisk doodle accent.
class SunburstDoodle extends StatelessWidget {
  const SunburstDoodle({
    super.key,
    this.size = 32,
    this.color = AppPalette.coral,
    this.rays = 10,
  });

  final double size;
  final Color color;
  final int rays;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _SunburstPainter(color: color, rays: rays),
      ),
    );
  }
}

class _SunburstPainter extends CustomPainter {
  const _SunburstPainter({required this.color, required this.rays});

  final Color color;
  final int rays;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final outer = size.width * 0.46;
    final inner = size.width * 0.14;
    final paint = Paint()
      ..color = color
      ..strokeWidth = math.max(1.5, size.width * 0.07)
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    for (var i = 0; i < rays; i++) {
      final angle = (2 * math.pi / rays) * i;
      final p1 = Offset(
        center.dx + math.cos(angle) * inner,
        center.dy + math.sin(angle) * inner,
      );
      final p2 = Offset(
        center.dx + math.cos(angle) * outer,
        center.dy + math.sin(angle) * outer,
      );
      canvas.drawLine(p1, p2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SunburstPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.rays != rays;
}

/// Playful arranged cluster of expressive geometric characters for hero art
/// and empty states.
class CharacterCluster extends StatelessWidget {
  const CharacterCluster({
    super.key,
    this.scale = 1.0,
  });

  final double scale;

  @override
  Widget build(BuildContext context) {
    final ink = AppColors.of(context).ink;
    return SizedBox(
      width: 240 * scale,
      height: 164 * scale,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 16 * scale,
            top: 22 * scale,
            child: SparkleDoodle(size: 20 * scale, color: ink),
          ),
          Positioned(
            right: 20 * scale,
            top: 8 * scale,
            child: SunburstDoodle(
              size: 26 * scale,
              color: AppPalette.coral,
            ),
          ),
          Positioned(
            left: 14 * scale,
            bottom: 8 * scale,
            child: MoodCharacter(
              kind: CharacterKind.curiousArch,
              size: 62 * scale,
              tilt: -0.14,
            ),
          ),
          Positioned(
            right: 12 * scale,
            bottom: 12 * scale,
            child: MoodCharacter(
              kind: CharacterKind.focusedTriangle,
              size: 64 * scale,
              tilt: 0.16,
            ),
          ),
          Positioned(
            top: 10 * scale,
            left: 52 * scale,
            child: MoodCharacter(
              kind: CharacterKind.calmSquircle,
              size: 60 * scale,
              tilt: -0.1,
            ),
          ),
          Positioned(
            top: 28 * scale,
            right: 44 * scale,
            child: MoodCharacter(
              kind: CharacterKind.joyfulClover,
              size: 58 * scale,
              tilt: 0.12,
            ),
          ),
          Positioned(
            bottom: 16 * scale,
            child: MoodCharacter(
              kind: CharacterKind.happyCircle,
              size: 86 * scale,
            ),
          ),
          Positioned(
            left: 42 * scale,
            top: 82 * scale,
            child: SparkleDoodle(size: 16 * scale, color: AppPalette.lavender),
          ),
          Positioned(
            right: 48 * scale,
            top: 72 * scale,
            child: SparkleDoodle(size: 15 * scale, color: AppPalette.yellow),
          ),
        ],
      ),
    );
  }
}
