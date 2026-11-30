import 'package:flutter_test/flutter_test.dart';
import 'package:horoskopium/domain/astrology/chart_calculation_result.dart';
import 'package:horoskopium/domain/astrology/celestial_position.dart';
import 'package:horoskopium/domain/astrology/classical_lot_calculator.dart';

void main() {
  const calculator = ClassicalLotCalculator();
  const cusps = <double>[5, 32, 61, 95, 126, 154, 185, 212, 241, 275, 306, 334];

  ChartCalculationResult chart({
    required double sun,
    required double moon,
    List<double> houseCusps = cusps,
    double? asc = 5,
  }) =>
      ChartCalculationResult(
        positions: [
          CelestialPosition(bodyId: 'sun', longitudeDegrees: sun),
          CelestialPosition(bodyId: 'moon', longitudeDegrees: moon),
        ],
        engineId: 'test-engine',
        engineVersion: '1.0',
        calculatedAtUtc: DateTime.utc(2000, 1, 1),
        ascendantLongitudeDegrees: asc,
        houseCuspsDegrees: houseCusps,
        requestedHouseSystem: houseCusps.isEmpty ? null : 'Placidus',
        effectiveHouseSystem: houseCusps.isEmpty ? null : 'Placidus',
      );

  test('day chart uses day formulas and identifies both lot houses', () {
    final result = calculator.calculate(chart(sun: 290, moon: 48))!;
    expect(result.sect, Sect.day);
    expect(result.sunHouse, 10);
    expect(result.fortune.longitudeDegrees, 123);
    expect(result.fortune.house, 4);
    expect(result.spirit.longitudeDegrees, 247);
    expect(result.spirit.house, 9);
  });

  test('night chart reverses the formulas', () {
    final result = calculator.calculate(chart(sun: 15, moon: 48))!;
    expect(result.sect, Sect.night);
    expect(result.sunHouse, 1);
    expect(result.fortune.longitudeDegrees, 332);
    expect(result.fortune.house, 12);
    expect(result.spirit.longitudeDegrees, 38);
    expect(result.spirit.house, 2);
  });

  test('missing house cusps do not guess sect', () {
    expect(
      calculator.calculate(chart(sun: 15, moon: 48, houseCusps: const <double>[])),
      isNull,
    );
  });

  test('missing ascendant does not calculate lots', () {
    expect(calculator.calculate(chart(sun: 15, moon: 48, asc: null)), isNull);
  });

  test('missing Sun or Moon does not calculate lots', () {
    final incomplete = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 15),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      ascendantLongitudeDegrees: 5,
      houseCuspsDegrees: cusps,
      requestedHouseSystem: 'Placidus',
      effectiveHouseSystem: 'Placidus',
    );
    expect(calculator.calculate(incomplete), isNull);
  });
}
