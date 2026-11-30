import 'celestial_position.dart';

/// A geometrically detected multi-body aspect figure.
class AspectPattern {
  const AspectPattern({required this.name, required this.bodyIds, required this.description});

  final String name;
  final List<String> bodyIds;
  final String description;
}

/// Detects common aspect figures from actual ecliptic longitudes.
///
/// Orbs are deliberately conservative defaults for pattern recognition and
/// are independent of the wider single-aspect display orbs.
class AspectPatternDetector {
  const AspectPatternDetector({
    this.trineOrb = 5,
    this.oppositionOrb = 6,
    this.squareOrb = 5,
    this.sextileOrb = 4,
    this.quincunxOrb = 3,
  });

  final double trineOrb;
  final double oppositionOrb;
  final double squareOrb;
  final double sextileOrb;
  final double quincunxOrb;

  List<AspectPattern> detect(List<CelestialPosition> positions) {
    if ([trineOrb, oppositionOrb, squareOrb, sextileOrb, quincunxOrb]
        .any((orb) => !orb.isFinite || orb < 0 || orb > 15)) {
      throw ArgumentError('Aspect pattern orbs must be between 0 and 15 degrees.');
    }
    if (positions.any((position) => !position.isValid) ||
        positions.map((position) => position.bodyId).toSet().length != positions.length) {
      throw ArgumentError('Aspect patterns require valid, unique body positions.');
    }

    final found = <AspectPattern>[];
    final count = positions.length;
    bool has(int a, int b, double angle, double orb) =>
        (_separation(positions[a].longitudeDegrees, positions[b].longitudeDegrees) - angle).abs() <= orb;
    List<String> ids(int a, int b, int c) => [
      positions[a].bodyId, positions[b].bodyId, positions[c].bodyId,
    ];

    // Grand Trine: all three pairs form trines.
    for (var a = 0; a < count; a++) {
      for (var b = a + 1; b < count; b++) {
        if (!has(a, b, 120, trineOrb)) continue;
        for (var c = b + 1; c < count; c++) {
          if (has(a, c, 120, trineOrb) && has(b, c, 120, trineOrb)) {
            found.add(AspectPattern(
              name: 'Großes Trigon',
              bodyIds: ids(a, b, c),
              description: 'Drei Faktoren bilden untereinander Trigone. In der astrologischen Symbolik wird dies häufig als harmonischer Fluss und leicht zugängliche Verbindung gedeutet.',
            ));
          }
        }
      }
    }

    // T-square: one opposition and a third body square to both ends.
    for (var a = 0; a < count; a++) {
      for (var b = a + 1; b < count; b++) {
        if (!has(a, b, 180, oppositionOrb)) continue;
        for (var c = 0; c < count; c++) {
          if (c == a || c == b) continue;
          if (has(a, c, 90, squareOrb) && has(b, c, 90, squareOrb)) {
            found.add(AspectPattern(
              name: 'T-Quadrat',
              bodyIds: ids(a, b, c),
              description: 'Eine Opposition wird von zwei Quadraten zu einem dritten Faktor ergänzt. Symbolisch kann dies einen markanten Spannungs- und Entwicklungsfokus anzeigen.',
            ));
          }
        }
      }
    }

    // Yod: a sextile base with both ends quincunx to the apex.
    for (var a = 0; a < count; a++) {
      for (var b = a + 1; b < count; b++) {
        if (!has(a, b, 60, sextileOrb)) continue;
        for (var c = 0; c < count; c++) {
          if (c == a || c == b) continue;
          if (has(a, c, 150, quincunxOrb) && has(b, c, 150, quincunxOrb)) {
            found.add(AspectPattern(
              name: 'Yod (Fingerzeig Gottes)',
              bodyIds: ids(a, b, c),
              description: 'Ein Sextil bildet die Basis; beide Basisfaktoren stehen in Quinkunx zum Spitzenfaktor. Die Figur wird symbolisch mit Anpassung und Neuorientierung verbunden.',
            ));
          }
        }
      }
    }

    // Kite: Grand Trine plus an opposition to one vertex and sextiles to the other two.
    for (var a = 0; a < count; a++) {
      for (var b = a + 1; b < count; b++) {
        if (!has(a, b, 120, trineOrb)) continue;
        for (var c = b + 1; c < count; c++) {
          if (!has(a, c, 120, trineOrb) || !has(b, c, 120, trineOrb)) continue;
          for (var d = 0; d < count; d++) {
            if (d == a || d == b || d == c) continue;
            final opposed = <int>[];
            if (has(d, a, 180, oppositionOrb) &&
                has(d, b, 60, sextileOrb) && has(d, c, 60, sextileOrb)) opposed.add(a);
            if (has(d, b, 180, oppositionOrb) &&
                has(d, a, 60, sextileOrb) && has(d, c, 60, sextileOrb)) opposed.add(b);
            if (has(d, c, 180, oppositionOrb) &&
                has(d, a, 60, sextileOrb) && has(d, b, 60, sextileOrb)) opposed.add(c);
            if (opposed.isNotEmpty) {
              found.add(AspectPattern(
                name: 'Drachenfigur',
                bodyIds: [...ids(a, b, c), positions[d].bodyId],
                description: 'Ein Großes Trigon wird durch eine Opposition und zwei Sextile ergänzt. Symbolisch verbindet die Figur vorhandene Harmonie mit einem gerichteten Spannungs- und Handlungsimpuls.',
              ));
            }
          }
        }
      }
    }

    return List.unmodifiable(found);
  }

  double _separation(double first, double second) {
    final difference = (first - second).abs() % 360;
    return difference > 180 ? 360 - difference : difference;
  }
}
