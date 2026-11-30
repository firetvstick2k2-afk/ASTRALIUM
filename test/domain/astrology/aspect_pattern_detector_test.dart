import 'package:flutter_test/flutter_test.dart';
import 'package:horoskopium/domain/astrology/aspect_pattern_detector.dart';
import 'package:horoskopium/domain/astrology/celestial_position.dart';

void main() {
  const detector = AspectPatternDetector();

  List<CelestialPosition> positions(List<double> longitudes) => [
    for (var i = 0; i < longitudes.length; i++)
      CelestialPosition(bodyId: 'body_$i', longitudeDegrees: longitudes[i]),
  ];

  test('detects a Grand Trine from three actual trines', () {
    final patterns = detector.detect(positions([0, 120, 240]));
    expect(patterns.any((pattern) => pattern.name == 'Großes Trigon'), isTrue);
  });

  test('detects a T-square from an opposition and two squares', () {
    final patterns = detector.detect(positions([0, 180, 90]));
    expect(patterns.any((pattern) => pattern.name == 'T-Quadrat'), isTrue);
  });

  test('detects a Yod from a sextile base and two quincunxes', () {
    final patterns = detector.detect(positions([0, 60, 210]));
    expect(patterns.any((pattern) => pattern.name == 'Yod (Fingerzeig Gottes)'), isTrue);
  });

  test('detects a Kite from a Grand Trine, opposition and two sextiles', () {
    final patterns = detector.detect(positions([0, 120, 240, 180]));
    expect(patterns.any((pattern) => pattern.name == 'Drachenfigur'), isTrue);
  });

  test('does not invent a pattern when one required aspect is outside orb', () {
    // 130° and 110° are both outside the 5° trine orb.
    final patterns = detector.detect(positions([0, 120, 250]));
    expect(patterns.any((pattern) => pattern.name == 'Großes Trigon'), isFalse);
  });

  test('rejects invalid or duplicate body positions', () {
    expect(
      () => detector.detect(const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 0),
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 120),
      ]),
      throwsArgumentError,
    );
  });
}
