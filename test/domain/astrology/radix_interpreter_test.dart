import 'package:flutter_test/flutter_test.dart';
import 'package:horoskopium/domain/astrology/chart_calculation_result.dart';
import 'package:horoskopium/domain/astrology/celestial_position.dart';
import 'package:horoskopium/domain/astrology/aspect_calculator.dart';
import 'package:horoskopium/domain/astrology/radix_interpreter.dart';

void main() {
  final chart = ChartCalculationResult(
    positions: const [
      CelestialPosition(bodyId: 'sun', longitudeDegrees: 15),
      CelestialPosition(bodyId: 'moon', longitudeDegrees: 48),
      CelestialPosition(bodyId: 'mercury', longitudeDegrees: 17, isRetrograde: true),
      CelestialPosition(bodyId: 'mars', longitudeDegrees: 200),
    ],
    engineId: 'test-engine',
    engineVersion: '1.0',
    calculatedAtUtc: DateTime.utc(2000, 1, 1),
    ascendantLongitudeDegrees: 5,
    houseCuspsDegrees: const [5, 32, 61, 95, 126, 154, 185, 212, 241, 275, 306, 334],
    requestedHouseSystem: 'Placidus',
    effectiveHouseSystem: 'Placidus',
  );

  const interpreter = RadixInterpreter();

  test('aspect interpretation explains the actual factors and their placements', () {
    final aspectChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'moon', longitudeDegrees: 100),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'sun',
          secondBodyId: 'moon',
          aspect: MajorAspect.square,
          exactAngleDegrees: 90,
          actualSeparationDegrees: 90,
          orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      houseCuspsDegrees: const [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330],
      requestedHouseSystem: 'Whole Sign',
      effectiveHouseSystem: 'Whole Sign',
    );

    final detailed = interpreter.interpret(aspectChart);
    final section = detailed.sections.firstWhere(
      (item) => item.title == 'Aspekte und innere Dynamik',
    );
    expect(section.body, contains('Sonne im Zeichen Widder und im 1. Haus'));
    expect(section.body, contains('Mond im Zeichen Krebs und im 4. Haus'));
    expect(section.body, contains('stehen in einem Quadrat zueinander'));
    expect(section.body, contains('unterschiedliche Anforderungen'));
    expect(section.body, isNot(contains('Der Winkel beschreibt eine symbolische Beziehung')));
  });

  test('chart-wide synthesis groups factors with multiple actual aspect links', () {
    final networkChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'moon', longitudeDegrees: 100),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 130),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'sun',
          secondBodyId: 'moon',
          aspect: MajorAspect.square,
          exactAngleDegrees: 90,
          actualSeparationDegrees: 90,
          orbDegrees: 0,
        ),
        CalculatedAspect(
          firstBodyId: 'sun',
          secondBodyId: 'mars',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      houseCuspsDegrees: const [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330],
      requestedHouseSystem: 'Whole Sign',
      effectiveHouseSystem: 'Whole Sign',
    );

    final result = interpreter.interpret(
      networkChart,
      depth: InterpretationDepth.professional,
    );
    final synthesis = result.sections.firstWhere(
      (section) => section.title == 'Verknüpfte Themenfelder',
    );
    expect(synthesis.body, contains('Sonne im Zeichen Widder'));
    expect(synthesis.body, contains('Mond im Zeichen Krebs'));
    expect(synthesis.body, contains('Mars im Zeichen Löwe'));
    expect(synthesis.body, contains('Quadrat'));
    expect(synthesis.body, contains('Trigon'));
    expect(synthesis.body, contains('mehrfach in das Aspektgefüge eingebunden'));
    expect(synthesis.body, contains('1 unterstützende Verbindung'));
    expect(synthesis.body, contains('1 Spannungsverbindung'));
    expect(synthesis.body, contains('engste Verbindung in dieser Gruppe'));
    expect(synthesis.body, contains('0.00° Orb'));
    expect(synthesis.subtitle, contains('Horoskopweite Knotenpunkte'));
  });


  test('medium planet narratives connect actual house topics and avoid boilerplate', () {
    final result = interpreter.interpret(chart);
    final sun = result.sections.firstWhere(
      (section) => section.title.startsWith('Sonne im'),
    );
    final moon = result.sections.firstWhere(
      (section) => section.title.startsWith('Mond im'),
    );
    final mercury = result.sections.firstWhere(
      (section) => section.title.startsWith('Merkur im'),
    );
    expect(sun.body, contains('Auftreten und persönliche Anfänge'));
    expect(sun.body, contains('eine eigene Richtung zu finden'));
    expect(moon.body, contains('Werte, Besitz und Selbstwert'));
    expect(moon.body, contains('das Gefühl von Sicherheit'));
    expect(mercury.body, contains('Gespräche und Lernen'));
    expect(mercury.body, contains('rückläufig'));
    for (final section in [sun, moon, mercury]) {
      expect(section.body, isNot(contains('Welche Seite davon in deinem Leben sichtbar wird')));
      expect(section.body, isNot(contains('gibt der Symbolik eine zusätzliche Färbung')));
    }
  });

  test('medium planet narrative omits house claims when house data is absent', () {
    final partial = ChartCalculationResult(
      positions: const [CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130)],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );
    final result = interpreter.interpret(partial);
    final jupiter = result.sections.firstWhere((section) => section.title == 'Jupiter im Löwe');
    expect(jupiter.body, contains('Jupiter im Zeichen Löwe'));
    expect(jupiter.body, isNot(contains('konkreten Lebensbezug')));
    expect(jupiter.body, isNot(contains('. Haus')));
  });

  test('detailed interpretation uses calculated signs and house placement', () {
    final result = interpreter.interpret(chart);
    expect(result.sections.any((s) => s.title == 'Persönliche Grundsignatur'), isTrue);
    expect(result.sections.any((s) => s.title.contains('Sonne im Widder · Haus 1')), isTrue);
    expect(result.sections.any((s) => s.title.contains('Merkur im Widder')), isTrue);
    expect(result.sections.map((s) => s.body).join('\n'), contains('rückläufig'));
  });

  test('detailed interpretation synthesizes Sun Moon and Ascendant together', () {
    final result = interpreter.interpret(chart);
    final synthesis = result.sections.firstWhere(
      (section) => section.title == 'Das Zusammenspiel deiner Grundpfeiler',
    );
    expect(synthesis.body, contains('Sonne im Zeichen Widder'));
    expect(synthesis.body, contains('Mond im Zeichen Stier'));
    expect(synthesis.body, contains('Aszendent im Zeichen Widder'));
    expect(synthesis.body, contains('unterschiedlichen Elementen'));
    expect(synthesis.body, contains('deine bewusste Ausrichtung'));
    expect(synthesis.body, isNot(contains('Deine Sonne steht im 1. Haus')));
    expect(synthesis.body, isNot(contains('Aspekte von Sonne und Mond')));
    expect(synthesis.body, isNot(contains('dreiteilige Grundstruktur')));
    expect(synthesis.body, isNot(contains('Fachliche Einordnung')));
  });

  test('professional core synthesis retains technical context beyond the medium reading', () {
    final professional = interpreter.interpret(
      chart,
      depth: InterpretationDepth.professional,
    );
    final synthesis = professional.sections.firstWhere(
      (section) => section.title == 'Das Zusammenspiel deiner Grundpfeiler',
    );

    expect(synthesis.body, contains('Sonne steht im Zeichen Widder'));
    expect(synthesis.body, contains('dreiteilige Grundstruktur'));
    expect(synthesis.body, contains('Fachliche Einordnung'));
    expect(synthesis.body, contains('Häuserbezug'));
  });

  test('Ascendant ruler is interpreted from its actual sign and house', () {
    final result = interpreter.interpret(chart);
    final ruler = result.sections.firstWhere(
      (section) => section.title == 'Herrscher des Aszendenten',
    );
    expect(ruler.body, contains('traditioneller Herrscher ist Mars'));
    expect(ruler.body, contains('im Zeichen Waage'));
    expect(ruler.body, contains('im 7. Haus'));
  });

  test('missing Ascendant ruler position is stated without guessing', () {
    final chartWithoutVenus = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 15),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      ascendantLongitudeDegrees: 45,
    );
    final result = interpreter.interpret(chartWithoutVenus);
    final ruler = result.sections.firstWhere(
      (section) => section.title == 'Herrscher des Aszendenten',
    );
    expect(ruler.body, contains('traditioneller Herrscher ist Venus'));
    expect(ruler.body, contains('Position ist im vorliegenden Berechnungsergebnis nicht enthalten'));
    expect(ruler.body, isNot(contains('im Zeichen Widder')));
  });

  test('professional planet sections use distinct factor-specific reflection prompts', () {
    final professional = interpreter.interpret(
      chart,
      depth: InterpretationDepth.professional,
    );
    final sun = professional.sections.firstWhere(
      (section) => section.title.startsWith('Sonne im'),
    );
    final mercury = professional.sections.firstWhere(
      (section) => section.title.startsWith('Merkur im'),
    );

    expect(sun.body, contains('Wo möchtest du deine eigene Richtung deutlicher zeigen'));
    expect(mercury.body, contains('Bei welchen Themen hilft dir ein offenes Gespräch'));
    expect(sun.body, isNot(contains('Die Stellung allein legt keine feste Verhaltensweise fest')));
    expect(mercury.body, isNot(contains('Die Stellung allein legt keine feste Verhaltensweise fest')));
  });

  test('compact highlights select the three closest aspects by orb', () {
    final aspectChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'moon', longitudeDegrees: 100),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 130),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 160),
        CelestialPosition(bodyId: 'venus', longitudeDegrees: 190),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'sun',
          secondBodyId: 'moon',
          aspect: MajorAspect.square,
          exactAngleDegrees: 90,
          actualSeparationDegrees: 95,
          orbDegrees: 5,
        ),
        CalculatedAspect(
          firstBodyId: 'sun',
          secondBodyId: 'mars',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120.2,
          orbDegrees: 0.2,
        ),
        CalculatedAspect(
          firstBodyId: 'sun',
          secondBodyId: 'jupiter',
          aspect: MajorAspect.sextile,
          exactAngleDegrees: 60,
          actualSeparationDegrees: 62,
          orbDegrees: 2,
        ),
        CalculatedAspect(
          firstBodyId: 'sun',
          secondBodyId: 'venus',
          aspect: MajorAspect.opposition,
          exactAngleDegrees: 180,
          actualSeparationDegrees: 179,
          orbDegrees: 1,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );

    final compact = interpreter.interpret(
      aspectChart,
      depth: InterpretationDepth.compact,
    );
    final highlights = compact.sections.firstWhere(
      (section) => section.title == 'Auffällige Verbindungen',
    );

    expect(highlights.subtitle, 'Die drei engsten berechneten Hauptaspekte');
    expect(highlights.body, contains('\n\n'));
    expect(highlights.body, isNot(contains(r'\n\n')));
    expect(highlights.body, contains('Mars'));
    expect(highlights.body, contains('Venus'));
    expect(highlights.body, contains('Jupiter'));
    expect(highlights.body, isNot(contains('Mond')));
    expect(
      highlights.body.indexOf('Mars'),
      lessThan(highlights.body.indexOf('Venus')),
    );
    expect(
      highlights.body.indexOf('Venus'),
      lessThan(highlights.body.indexOf('Jupiter')),
    );
  });

  test('compact interpretation is shorter and focuses on chart highlights', () {
    final compact = interpreter.interpret(chart, depth: InterpretationDepth.compact);
    final professional = interpreter.interpret(chart, depth: InterpretationDepth.professional);
    expect(compact.sections.first.title, 'Dein erster Überblick');
    expect(compact.sections.any((s) => s.title == 'Ein Blick auf deine Wurzeln'), isFalse);
    expect(compact.sections.any((s) => s.title == 'Dein erster Überblick'), isTrue);
    final rootedChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 15),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 105),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      houseCuspsDegrees: const [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330],
      requestedHouseSystem: 'Whole Sign',
      effectiveHouseSystem: 'Whole Sign',
    );
    final roots = interpreter.interpret(
      rootedChart,
      depth: InterpretationDepth.compact,
    ).sections.firstWhere((section) => section.title == 'Ein Blick auf deine Wurzeln');
    expect(roots.body, contains('Mars'));
    expect(roots.body, isNot(contains('Besonders auffällig ist')));
    expect(roots.body, isNot(contains('tatsächlich besetzt')));
    expect(compact.sections.any((s) => s.title == 'Dein Weg nach vorn'), isTrue);
    expect(compact.sections.any((s) => s.title.contains('Merkur im Widder')), isFalse);
    expect(professional.sections.length, greaterThan(compact.sections.length));
  });

  test('compact interpretation includes a chart-grounded developmental synthesis', () {
    final compact = interpreter.interpret(chart, depth: InterpretationDepth.compact);
    final synthesis = compact.sections.firstWhere(
      (section) => section.title == 'Was deine Konstellation verbindet',
    );
    expect(synthesis.body, contains('Deine Sonne im Zeichen Widder'));
    expect(synthesis.body, contains('dein Mond im Zeichen Stier'));
    expect(synthesis.body, contains('Entwicklungschance'));
    expect(synthesis.body, isNot(contains('In deinem Horoskop erzählen Sonne, Mond und Aszendent')));
    final overview = compact.sections.firstWhere(
      (section) => section.title == 'Dein erster Überblick',
    );
    expect(overview.body, contains('Die Sonne'));
    expect(overview.body, contains('Der Mond'));
    expect(overview.body, contains('Der Aszendent'));
  });

  test('luminary synthesis uses actual Saturn aspects for a specific reflection', () {
    final saturnChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 15),
        CelestialPosition(bodyId: 'moon', longitudeDegrees: 48),
        CelestialPosition(bodyId: 'saturn', longitudeDegrees: 138),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'moon',
          secondBodyId: 'saturn',
          aspect: MajorAspect.square,
          exactAngleDegrees: 90,
          actualSeparationDegrees: 90,
          orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      ascendantLongitudeDegrees: 5,
      houseCuspsDegrees: const [5, 32, 61, 95, 126, 154, 185, 212, 241, 275, 306, 334],
      requestedHouseSystem: 'Placidus',
      effectiveHouseSystem: 'Placidus',
    );
    final compact = interpreter.interpret(
      saturnChart,
      depth: InterpretationDepth.compact,
    );
    final synthesis = compact.sections.firstWhere(
      (section) => section.title == 'Was deine Konstellation verbindet',
    );
    expect(synthesis.body, contains('Saturn'));
    expect(synthesis.body, contains('Verantwortung, Grenzen und hohe Ansprüche'));
    expect(synthesis.body, contains('Erholung nicht erst dann zuzulassen'));
    expect(synthesis.body, contains('Entwicklungschance'));
  });

  test('detailed interpretation follows traditional sign rulers', () {
    final result = interpreter.interpret(chart);
    final rulers = result.sections.firstWhere(
      (section) => section.title == 'Zeichenherrscher und Dispositoren',
    );
    expect(rulers.body, contains('Sonne im Zeichen Widder: Herrscher Mars im Zeichen Waage'));
    expect(rulers.body, contains('Herrscher Venus (Position nicht im Ergebnis vorhanden)'));
  });

  test('detailed interpretation identifies traditional essential dignities', () {
    final result = interpreter.interpret(chart);
    final dignities = result.sections.firstWhere(
      (section) => section.title == 'Wesentliche Würden und Schwächen',
    );
    expect(dignities.body, contains('Sonne (Widder): in Erhöhung'));
    expect(dignities.body, contains('Mond (Stier): in Erhöhung'));
    expect(dignities.body, contains('Mars (Waage): im Exil'));
  });

  test('Mercury can be both in domicile and exaltation in Virgo', () {
    final mercuryChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'mercury', longitudeDegrees: 165),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );
    final result = interpreter.interpret(mercuryChart);
    final dignities = result.sections.firstWhere(
      (section) => section.title == 'Wesentliche Würden und Schwächen',
    );
    expect(
      dignities.body,
      contains('Merkur (Jungfrau): im Domizil und in Erhöhung nahe dem exakten Erhöhungsgrad'),
    );
  });

  test('detailed interpretation summarizes elements and modalities', () {
    final result = interpreter.interpret(chart);
    final balance = result.sections.firstWhere(
      (section) => section.title == 'Elemente und Modalitäten',
    );
    expect(balance.body, contains('Elementverteilung'));
    expect(balance.body, contains('Modalitäten'));
    expect(balance.body, contains('Feuer: 2'));
    expect(balance.body, contains('Erde: 1'));
  });

  test('detailed interpretation includes detected aspect figures', () {
    final figureChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 0),
        CelestialPosition(bodyId: 'moon', longitudeDegrees: 120),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 240),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );
    final result = interpreter.interpret(figureChart);
    final figures = result.sections.firstWhere(
      (section) => section.title == 'Aspektfiguren',
    );
    expect(figures.body, contains('Großes Trigon'));
    expect(figures.body, contains('Sonne, Mond, Mars'));
  });

  test('detailed interpretation includes classical lots when sect is known', () {
    final result = interpreter.interpret(chart);
    final lots = result.sections.firstWhere(
      (section) => section.title == 'Klassische Lots',
    );
    expect(lots.subtitle, contains('Nachthoroskop'));
    expect(lots.body, contains('Glückspunkt: Fische bei 332.00° · Haus 11'));
    expect(lots.body, contains('Geistpunkt: Stier bei 38.00° · Haus 2'));
  });

  test('detailed interpretation presents the lunar nodes as one axis', () {
    final nodeChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'north_node_mean', longitudeDegrees: 45),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      houseCuspsDegrees: const [5, 32, 61, 95, 126, 154, 185, 212, 241, 275, 306, 334],
      requestedHouseSystem: 'Placidus',
      effectiveHouseSystem: 'Placidus',
    );
    final result = interpreter.interpret(nodeChart);
    final axis = result.sections.firstWhere((section) => section.title == 'Mondknotenachse');
    expect(axis.body, contains('Mittlerer nördlicher Mondknoten: Stier'));
    expect(axis.body, contains('Südlicher Mondknoten: Skorpion'));
    expect(result.sections.where((section) => section.title.startsWith('Mondknoten im')).isEmpty, isTrue);
  });

  test('both readings compare variants across the zodiac boundary', () {
    final variants = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'north_node_true', longitudeDegrees: 1),
        CelestialPosition(bodyId: 'north_node_mean', longitudeDegrees: 359),
        CelestialPosition(bodyId: 'lilith_osculating', longitudeDegrees: 42),
        CelestialPosition(bodyId: 'lilith_mean', longitudeDegrees: 41),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000),
      houseCuspsDegrees: const [0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330],
      requestedHouseSystem: 'Whole Sign',
      effectiveHouseSystem: 'Whole Sign',
    );
    for (final depth in [InterpretationDepth.detailed, InterpretationDepth.professional]) {
      final sections = interpreter.interpret(variants, depth: depth).sections;
      final axis = sections.singleWhere((s) => s.title == 'Mondknotenachse').body;
      expect(axis, contains('Mittlerer nördlicher Mondknoten: Fische · Haus 12'));
      expect(axis, contains('Südlicher Mondknoten: Jungfrau · Haus 6'));
      expect(axis, contains('Wahrer nördlicher Mondknoten: Widder · Haus 1'));
      expect(axis, contains('Südlicher Mondknoten: Waage · Haus 7'));
      final lilith = sections.singleWhere((s) => s.title.startsWith('Schwarze Mond-Lilith (wahre')).body;
      expect(lilith, contains('dieselbe Zeichenqualität (Stier)'));
      expect(lilith, contains('Werte, Besitz und Selbstwert'));
      expect(lilith, isNot(contains('Asteroiden')));
      if (depth == InterpretationDepth.professional) {
        expect(axis, contains('2.00°'));
        expect(lilith, contains('1.00°'));
      } else {
        expect(axis, isNot(contains('ekliptikaler Länge')));
      }
    }
  });

  test('true node alone needs neither a mean position nor houses', () {
    final data = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'north_node_true', longitudeDegrees: 15),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000),
    );
    final axis = interpreter.interpret(data).sections.singleWhere(
      (s) => s.title == 'Mondknotenachse',
    );
    expect(axis.body, contains('Wahrer nördlicher Mondknoten: Widder'));
    expect(axis.body, isNot(contains('Haus')));
    expect(axis.body, isNot(contains('Mittlerer')));
  });

  test('Lilith interpretation distinguishes mean and osculating definitions', () {
    final lilithChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'lilith_mean', longitudeDegrees: 45),
        CelestialPosition(bodyId: 'lilith_osculating', longitudeDegrees: 75),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );
    final result = interpreter.interpret(lilithChart);
    final mean = result.sections.firstWhere((section) => section.title.startsWith('Schwarze Mond-Lilith (mittlere)'));
    final trueLilith = result.sections.firstWhere((section) => section.title.startsWith('Schwarze Mond-Lilith (wahre/osculierende)'));
    expect(mean.body, contains('glättet die Bewegung'));
    expect(trueLilith.body, contains('momentanen oskulierenden Mondapogäum'));
    expect(mean.body, contains('Asteroiden 1181 Lilith'));
  });

  test('missing house data is not invented', () {
    final withoutHouses = ChartCalculationResult(
      positions: const [CelestialPosition(bodyId: 'sun', longitudeDegrees: 15)],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );
    final result = interpreter.interpret(withoutHouses);
    expect(result.sections.any((s) => s.title.contains('Haus')), isFalse);
  });

  test('invalid chart produces no interpretation', () {
    final invalid = ChartCalculationResult(
      positions: const [CelestialPosition(bodyId: 'sun', longitudeDegrees: 15)],
      engineId: '',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );
    expect(interpreter.interpret(invalid).sections, isEmpty);
  });
  test('detailed reading introduces individual factors before chart-wide house syntheses', () {
    final result = interpreter.interpret(chart);
    final titles = result.sections.map((section) => section.title).toList();
    final sunIndex = titles.indexWhere((title) => title.startsWith('Sonne im '));
    final recurringIndex = titles.indexOf('Wiederkehrende Themen und Dispositor-Verbindungen');
    final houseRulerIndex = titles.indexOf('Herrscher der zwölf Häuser');

    expect(sunIndex, greaterThan(-1));
    expect(recurringIndex, greaterThan(sunIndex));
    expect(houseRulerIndex, greaterThan(sunIndex));
  });

  test('recurring themes group shared houses and converging dispositor paths', () {
    final recurringChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'moon', longitudeDegrees: 20),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 190),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
        CelestialPosition(bodyId: 'venus', longitudeDegrees: 160),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      ascendantLongitudeDegrees: 0,
      houseCuspsDegrees: const [
        0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330,
      ],
      requestedHouseSystem: 'Equal',
      effectiveHouseSystem: 'Equal',
    );

    final result = interpreter.interpret(recurringChart);
    final synthesis = result.sections.firstWhere(
      (section) => section.title == 'Wiederkehrende Themen und Dispositor-Verbindungen',
    );

    expect(synthesis.body, contains('1. Haus'));
    expect(synthesis.body, contains('Sonne, Mond'));
    expect(synthesis.body, contains('führen zu Mars'));
    expect(synthesis.body, contains('Jupiter'));
    expect(synthesis.body, contains('Sonne'));
    expect(synthesis.body, contains('Der traditionelle Herrscher Mars verbindet mehrere Hausbereiche'));
    expect(synthesis.body, contains('Haus 1'));
    expect(synthesis.body, contains('Haus 8'));
    expect(synthesis.body, contains('im Zeichen Waage und im 7. Haus'));
  });

  test('house ruler synthesis follows actual rulers into their occupied houses', () {
    final houseRulerChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 200),
        CelestialPosition(bodyId: 'venus', longitudeDegrees: 220),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      houseCuspsDegrees: const [
        0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330,
      ],
      requestedHouseSystem: 'Whole Sign',
      effectiveHouseSystem: 'Whole Sign',
    );
    final result = interpreter.interpret(houseRulerChart);
    final synthesis = result.sections.firstWhere(
      (section) => section.title == 'Herrscher der zwölf Häuser',
    );

    expect(synthesis.body, contains('Haus 1'));
    expect(synthesis.body, contains('Haus 8'));
    expect(synthesis.body, contains('Mars steht im Zeichen Waage und im 7. Haus'));
    expect(synthesis.body, contains('führen über ihre jeweiligen traditionellen Herrscher in das 7. Haus'));
    expect(synthesis.body, contains('gemeinsamen Zielpunkt'));
  });

  test('recurring theme synthesis does not invent house emphasis without cusps', () {
    final noCusps = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'moon', longitudeDegrees: 20),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 190),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );

    final result = interpreter.interpret(noCusps);
    final synthesis = result.sections.firstWhere(
      (section) => section.title == 'Wiederkehrende Themen und Dispositor-Verbindungen',
    );
    expect(synthesis.body, isNot(contains('Lebensbereich ist das')));
    expect(synthesis.body, contains('Dispositorenwege'));
  });

  test('factor interpretation integrates its actual aspects and rulership network', () {
    final jupiterChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 250),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'sun',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'mars',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      ascendantLongitudeDegrees: 150,
      houseCuspsDegrees: const [
        150, 180, 210, 240, 270, 300, 330, 0, 30, 60, 90, 120,
      ],
      requestedHouseSystem: 'Equal',
      effectiveHouseSystem: 'Equal',
    );

    final result = interpreter.interpret(
      jupiterChart,
      depth: InterpretationDepth.professional,
    );
    final jupiter = result.sections.firstWhere(
      (section) => section.title == 'Jupiter im Löwe · Haus 12',
    );

    expect(jupiter.body, contains('Sonne durch den Aspekt Trigon'));
    expect(jupiter.body, contains('Mars durch den Aspekt Trigon'));
    expect(jupiter.body, contains('Partnerfaktor Sonne steht im Zeichen Widder und im 8. Haus'));
    expect(jupiter.body, contains('Partnerfaktor Mars steht im Zeichen Schütze und im 4. Haus'));
    expect(jupiter.body, contains('Zeichenherrscher von Jupiter ist Sonne'));
    expect(jupiter.body, contains('Jupiter ist zugleich traditioneller Zeichenherrscher von Mars im Schütze und Haus 4'));
    expect(jupiter.body, contains('Im 12. Haus'));
  });


  test('medium factor context names actual aspect partners without repeating full explanations', () {
    final medium = interpreter.interpret(
      ChartCalculationResult(
        positions: const [
          CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
          CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
          CelestialPosition(bodyId: 'mars', longitudeDegrees: 250),
        ],
        aspects: const [
          CalculatedAspect(
            firstBodyId: 'jupiter',
            secondBodyId: 'sun',
            aspect: MajorAspect.trine,
            exactAngleDegrees: 120,
            actualSeparationDegrees: 120,
            orbDegrees: 0,
          ),
          CalculatedAspect(
            firstBodyId: 'jupiter',
            secondBodyId: 'mars',
            aspect: MajorAspect.trine,
            exactAngleDegrees: 120,
            actualSeparationDegrees: 120,
            orbDegrees: 0,
          ),
        ],
        engineId: 'test-engine',
        engineVersion: '1.0',
        calculatedAtUtc: DateTime.utc(2000, 1, 1),
      ),
    );
    final jupiter = medium.sections.firstWhere(
      (section) => section.title == 'Jupiter im Löwe',
    );

    expect(jupiter.body, contains('Verbindungen im Horoskop'));
    expect(jupiter.body, contains('Sonne (Trigon)'));
    expect(jupiter.body, contains('Mars (Trigon)'));
    expect(jupiter.body, contains('Unterstützende Anknüpfungspunkte:'));
    expect(jupiter.body, isNot(contains('ist mit diesem Themenbereich')));
    expect(jupiter.body, isNot(contains('Orb 0.00°')));
    expect(jupiter.body, isNot(contains('Partnerfaktor')));
    expect(jupiter.body, isNot(contains('traditioneller Zeichenherrscher')));
  });



  test('medium chart synthesis connects real aspect partners, houses and ruler', () {
    final jupiterChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 220),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'jupiter', secondBodyId: 'sun',
          aspect: MajorAspect.trine, exactAngleDegrees: 120,
          actualSeparationDegrees: 120, orbDegrees: 0,
        ),
        CalculatedAspect(
          firstBodyId: 'jupiter', secondBodyId: 'mars',
          aspect: MajorAspect.square, exactAngleDegrees: 90,
          actualSeparationDegrees: 90, orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      ascendantLongitudeDegrees: 150,
      houseCuspsDegrees: const [150, 180, 210, 240, 270, 300, 330, 0, 30, 60, 90, 120],
      requestedHouseSystem: 'Equal',
      effectiveHouseSystem: 'Equal',
    );
    final medium = interpreter.interpret(jupiterChart);
    final synthesis = medium.sections.firstWhere(
      (section) => section.title == 'Dein Horoskop im Zusammenhang',
    );
    expect(synthesis.body, contains('Jupiter im Zeichen Löwe, Haus 12'));
    expect(synthesis.body, contains('Unterstützung kommt symbolisch von Sonne in Haus 8'));
    expect(synthesis.body, contains('Eine andere Anforderung bringt Mars in Haus 3'));
    expect(synthesis.body, contains('Zeichenherrscher von Jupiter ist Sonne'));
    expect(synthesis.body, isNot(contains('0.00° Orb')));
    expect(synthesis.body, contains('Rückzug und innere Prozesse'));
    final compact = interpreter.interpret(jupiterChart, depth: InterpretationDepth.compact);
    expect(compact.sections.any((s) => s.title == synthesis.title), isFalse);
  });

  test('medium chart synthesis does not invent a connection without calculated aspects', () {
    final result = interpreter.interpret(chart);
    expect(result.sections.any((s) => s.title == 'Dein Horoskop im Zusammenhang'), isFalse);
  });

  test('medium house summary does not repeat the same explanatory sentence for every house', () {
    final result = interpreter.interpret(chart);
    final houses = result.sections.firstWhere((s) => s.title == 'Herrscher der zwölf Häuser');
    expect(houses.body, isNot(contains('Das verknüpft die Themen dieses Hauses symbolisch')));
    expect(houses.body, contains('Mars'));
  });

  test('whole-chart synthesis integrates house topics routed through its shared center', () {
    final routedChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 250),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'sun',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'mars',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
      houseCuspsDegrees: const [
        0, 30, 60, 90, 120, 150, 180, 210, 240, 270, 300, 330,
      ],
      requestedHouseSystem: 'Whole Sign',
      effectiveHouseSystem: 'Whole Sign',
    );

    final result = interpreter.interpret(
      routedChart,
      depth: InterpretationDepth.professional,
    );
    final synthesis = result.sections.firstWhere(
      (section) => section.title == 'Gesamtsynthese des Radix',
    );

    expect(synthesis.body, contains('Jupiter bildet einen gemeinsamen Schwerpunkt'));
    expect(synthesis.body, contains('traditioneller Herrscher von Haus 9'));
    expect(synthesis.body, contains('Haus 12'));
    expect(synthesis.body, contains('Horizonterweiterung und Sinnsuche'));
  });

  test('whole-chart synthesis does not invent house links without complete cusps', () {
    final chartWithoutCusps = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 250),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'sun',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'mars',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );

    final result = interpreter.interpret(
      chartWithoutCusps,
      depth: InterpretationDepth.professional,
    );
    final synthesis = result.sections.firstWhere(
      (section) => section.title == 'Gesamtsynthese des Radix',
    );

    expect(synthesis.body, contains('Jupiter bildet einen gemeinsamen Schwerpunkt'));
    expect(synthesis.body, isNot(contains('traditioneller Herrscher von Haus')));
  });

  test('whole-chart synthesis connects an aspect hub with converging dispositors only in professional output', () {
    final integratedChart = ChartCalculationResult(
      positions: const [
        CelestialPosition(bodyId: 'sun', longitudeDegrees: 10),
        CelestialPosition(bodyId: 'jupiter', longitudeDegrees: 130),
        CelestialPosition(bodyId: 'mars', longitudeDegrees: 250),
      ],
      aspects: const [
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'sun',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
        CalculatedAspect(
          firstBodyId: 'jupiter',
          secondBodyId: 'mars',
          aspect: MajorAspect.trine,
          exactAngleDegrees: 120,
          actualSeparationDegrees: 120,
          orbDegrees: 0,
        ),
      ],
      engineId: 'test-engine',
      engineVersion: '1.0',
      calculatedAtUtc: DateTime.utc(2000, 1, 1),
    );

    final medium = interpreter.interpret(integratedChart);
    expect(
      medium.sections.any((section) => section.title == 'Verknüpfte Themenfelder'),
      isFalse,
    );
    expect(
      medium.sections.any((section) => section.title == 'Gesamtsynthese des Radix'),
      isFalse,
    );

    final professional = interpreter.interpret(
      integratedChart,
      depth: InterpretationDepth.professional,
    );
    final synthesis = professional.sections.firstWhere(
      (section) => section.title == 'Gesamtsynthese des Radix',
    );
    expect(synthesis.body, contains('Jupiter bildet einen gemeinsamen Schwerpunkt'));
    expect(synthesis.body, contains('Sonne, Mars'));
    expect(synthesis.body, contains('Aspektverbindungen'));
    expect(synthesis.body, contains('traditionelle Dispositor'));

    final compact = interpreter.interpret(
      integratedChart,
      depth: InterpretationDepth.compact,
    );
    expect(
      compact.sections.any((section) => section.title == 'Gesamtsynthese des Radix'),
      isFalse,
    );
  });


}
