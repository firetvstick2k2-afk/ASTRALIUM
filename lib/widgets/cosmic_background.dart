import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Shared ASTRALIUM night-sky treatment for the home screen and subpages.
class CosmicBackground extends StatelessWidget {
  const CosmicBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF071326),
                Color(0xFF142847),
                Color(0xFF0A1428),
              ],
            ),
          ),
        ),
        const IgnorePointer(child: CustomPaint(painter: _CosmicPainter())),
        child,
      ],
    );
  }
}

class _CosmicPainter extends CustomPainter {
  const _CosmicPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final random = math.Random(2709);

    // A denser field with a clear range of star sizes and soft halos.
    for (var i = 0; i < 260; i++) {
      final point = Offset(
        random.nextDouble() * size.width,
        random.nextDouble() * size.height,
      );
      final bright = i % 9 == 0;
      final brilliant = i % 31 == 0;
      final radius = brilliant ? 2.0 : bright ? 1.25 : .55 + random.nextDouble() * .55;
      final color = brilliant
          ? const Color(0xFFFFE6AD)
          : bright
              ? const Color(0xFFE9D5A5)
              : const Color(0xFFDCE8FA);
      if (bright) {
        canvas.drawCircle(
          point,
          radius * (brilliant ? 4.2 : 3.1),
          Paint()
            ..color = color.withOpacity(brilliant ? .19 : .13)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
        );
      }
      canvas.drawCircle(
        point,
        radius,
        Paint()..color = color.withOpacity(brilliant ? .98 : bright ? .9 : .68),
      );
      if (brilliant) {
        final glint = Paint()
          ..color = color.withOpacity(.58)
          ..strokeWidth = .65;
        canvas.drawLine(point.translate(-5, 0), point.translate(5, 0), glint);
        canvas.drawLine(point.translate(0, -5), point.translate(0, 5), glint);
      }
    }

    // Recognizable, connected constellation motifs, repeated subtly down long pages.
    const patterns = <List<Offset>>[
      [Offset(.08,.17), Offset(.15,.12), Offset(.21,.18), Offset(.27,.10), Offset(.34,.15)],
      [Offset(.66,.13), Offset(.72,.20), Offset(.80,.16), Offset(.87,.24), Offset(.94,.18)],
      [Offset(.10,.49), Offset(.17,.43), Offset(.23,.50), Offset(.30,.45), Offset(.36,.54)],
      [Offset(.63,.53), Offset(.70,.46), Offset(.77,.51), Offset(.84,.44), Offset(.92,.50)],
      [Offset(.12,.82), Offset(.19,.76), Offset(.26,.84), Offset(.32,.78), Offset(.39,.86)],
      [Offset(.62,.83), Offset(.69,.75), Offset(.76,.82), Offset(.84,.76), Offset(.91,.85)],
    ];
    final constellationLine = Paint()
      ..color = const Color(0xFFD8BD83).withOpacity(.52)
      ..strokeWidth = 1.05
      ..style = PaintingStyle.stroke;
    final constellationStar = Paint()..color = const Color(0xFFFFE4A8).withOpacity(.96);
    for (final pattern in patterns) {
      final points = pattern
          .map((p) => Offset(p.dx * size.width, p.dy * size.height))
          .toList();
      final path = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i < points.length; i++) {
        path.lineTo(points[i].dx, points[i].dy);
      }
      canvas.drawPath(path, constellationLine);
      for (var i = 0; i < points.length; i++) {
        canvas.drawCircle(points[i], i == 2 ? 2.35 : 1.8, constellationStar);
      }
    }

    final nebula = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF7162B4).withOpacity(.20),
          const Color(0xFF315D83).withOpacity(.08),
          Colors.transparent,
        ],
        stops: const [0, .48, 1],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * .76, size.height * .34),
        radius: size.width * .72,
      ));
    canvas.drawCircle(
      Offset(size.width * .76, size.height * .34),
      size.width * .72,
      nebula,
    );
  }

  @override
  bool shouldRepaint(covariant _CosmicPainter oldDelegate) => false;
}
