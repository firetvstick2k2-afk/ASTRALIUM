import 'package:flutter_test/flutter_test.dart';
import 'package:horoskopium/application/ports/ephemeris_engine.dart';
import 'package:horoskopium/application/use_cases/companion_reading.dart';
import 'package:horoskopium/domain/astrology/celestial_position.dart';
import 'package:horoskopium/domain/astrology/chart_calculation_input.dart';
import 'package:horoskopium/domain/astrology/chart_calculation_result.dart';
import 'package:horoskopium/models/animal_companion.dart';
import 'package:horoskopium/models/birth_profile.dart';

class _Engine implements EphemerisEngine {
  _Engine(this.samples);
  final List<double> samples;
  @override
  String get engineId => 'test';
  @override
  String get engineVersion => '1';
  @override
  Future<ChartCalculationResult> calculate(ChartCalculationInput input) async {
    return ChartCalculationResult(
      positions: [CelestialPosition(bodyId: 'sun', longitudeDegrees: samples.removeAt(0))],
      calculatedAtUtc: input.utcDateTime,
      engineId: engineId,
      engineVersion: engineVersion,
    );
  }
}

void main() {
  final human = BirthProfile(id: 'h', name: 'Alex', birthDate: DateTime(1995, 2, 1));
  AnimalCompanion animal(AnimalDateAccuracy accuracy) => AnimalCompanion(
    id: 'a', humanProfileId: 'h', name: 'Mika', species: 'Katze',
    birthDate: DateTime(2018, 3, 5), birthDateAccuracy: accuracy,
    sharedStartDate: DateTime(2020, 5, 1), sharedStartPlace: 'Bonn',
    relationshipStory: 'Unser Platz am Fenster.',
    whatAnimalGives: 'Trost', whatHumanGives: 'Geborgenheit',
  );

  test('personal reading works without an engine', () async {
    final result = await CompanionReading.create(human, animal(AnimalDateAccuracy.unknown), null);
    expect(result.chapters, hasLength(5));
    expect(result.chapters.first.body, contains('1.5.2020 in Bonn'));
    expect(result.chapters[1].body, contains('Geborgenheit'));
    expect(result.chapters[1].body, contains('Trost'));
    expect(result.chapters[2].body, contains('Atemzug'));
    expect(result.chapters.last.body, contains('Unser Platz am Fenster.'));
  });

  test('approximate birth never borrows the sign of the shared start', () async {
    final engine = _Engine([40, 42, 100, 102]);
    final result = await CompanionReading.create(human, animal(AnimalDateAccuracy.approximate), engine);
    expect(result.chapters.first.body, contains('Stier'));
    expect(result.chapters[2].body, isNot(contains('Geburtssonne')));
    expect(result.chapters[1].body, contains('Deine Sonne im Zeichen Krebs'));
    expect(result.chapters[1].body, isNot(contains('Geburtssonne')));
    expect(engine.samples, isEmpty);
  });

  test('uncertain event leaves a separate birth comparison intact', () async {
    final result = await CompanionReading.create(
      human, animal(AnimalDateAccuracy.exact), _Engine([359, 1, 342, 344, 310, 312]),
    );
    expect(result.chapters.first.body, isNot(contains('Sonne')));
    expect(result.chapters[2].body, contains('Fische'));
    expect(result.chapters[2].body, contains('Wassermann'));
  });

  test('both gifts are interpreted without prompting for answers', () async {
    const pet = AnimalCompanion(
      id: 'a', humanProfileId: 'h', name: 'Gismo', species: 'Katze',
    );
    final result = await CompanionReading.create(human, pet, null);
    final text = result.chapters[1].body;
    expect(text, contains('Du könntest Gismo'));
    expect(text, contains('Und Gismo könnte dir'));
    expect(text, isNot(contains('?')));
  });
}
