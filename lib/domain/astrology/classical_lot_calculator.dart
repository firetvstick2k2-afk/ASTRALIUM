import 'chart_calculation_result.dart';
import 'celestial_position.dart';

/// Day/night classification inferred from the Sun's calculated house.
enum Sect { day, night }

/// One traditional lot calculated from already verified chart positions.
class ClassicalLot {
  const ClassicalLot({
    required this.name,
    required this.longitudeDegrees,
    required this.house,
  });

  final String name;
  final double longitudeDegrees;
  final int house;
}

/// The two principal lots with the sect used for their formulas.
class ClassicalLotsResult {
  const ClassicalLotsResult({
    required this.sect,
    required this.fortune,
    required this.spirit,
    required this.sunHouse,
  });

  final Sect sect;
  final ClassicalLot fortune;
  final ClassicalLot spirit;
  final int sunHouse;
}

/// Calculates the traditional Lots of Fortune and Spirit.
///
/// The day formula for Fortune is ASC + Moon - Sun; at night it is
/// ASC + Sun - Moon. The Lot of Spirit uses the inverse formula.
/// Sect is determined from the Sun's house: houses 7–12 are above
/// the horizon, houses 1–6 below it. If the chart lacks a complete set
/// of house cusps or any required position, no result is returned.
class ClassicalLotCalculator {
  const ClassicalLotCalculator();

  ClassicalLotsResult? calculate(ChartCalculationResult chart) {
    if (!chart.isValid || chart.houseCuspsDegrees.length != 12 ||
        chart.ascendantLongitudeDegrees == null) {
      return null;
    }
    final sun = _find(chart.positions, 'sun');
    final moon = _find(chart.positions, 'moon');
    if (sun == null || moon == null) return null;

    final sunHouse = _houseOf(sun.longitudeDegrees, chart.houseCuspsDegrees);
    if (sunHouse == null) return null;
    final sect = sunHouse >= 7 ? Sect.day : Sect.night;
    final asc = chart.ascendantLongitudeDegrees!;
    final fortuneLongitude = _normalize(
      sect == Sect.day
          ? asc + moon.longitudeDegrees - sun.longitudeDegrees
          : asc + sun.longitudeDegrees - moon.longitudeDegrees,
    );
    final spiritLongitude = _normalize(
      sect == Sect.day
          ? asc + sun.longitudeDegrees - moon.longitudeDegrees
          : asc + moon.longitudeDegrees - sun.longitudeDegrees,
    );

    final fortuneHouse =
        _houseOf(fortuneLongitude, chart.houseCuspsDegrees);
    final spiritHouse = _houseOf(spiritLongitude, chart.houseCuspsDegrees);
    if (fortuneHouse == null || spiritHouse == null) return null;

    return ClassicalLotsResult(
      sect: sect,
      sunHouse: sunHouse,
      fortune: ClassicalLot(
        name: 'Glückspunkt',
        longitudeDegrees: fortuneLongitude,
        house: fortuneHouse,
      ),
      spirit: ClassicalLot(
        name: 'Geistpunkt',
        longitudeDegrees: spiritLongitude,
        house: spiritHouse,
      ),
    );
  }

  CelestialPosition? _find(List<CelestialPosition> positions, String id) {
    for (final position in positions) {
      if (position.bodyId == id) return position;
    }
    return null;
  }

  int? _houseOf(double longitude, List<double> cusps) {
    for (var i = 0; i < 12; i++) {
      final span = _normalize(cusps[(i + 1) % 12] - cusps[i]);
      final offset = _normalize(longitude - cusps[i]);
      if (span > 0 && offset < span) return i + 1;
    }
    return null;
  }

  double _normalize(double value) => (value % 360 + 360) % 360;
}
