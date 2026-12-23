import 'aspect_calculator.dart';
import 'chart_calculation_result.dart';
import 'celestial_position.dart';
import 'aspect_pattern_detector.dart';
import 'classical_lot_calculator.dart';

/// Deutungstiefe verändert nur Umfang und Sprache, niemals die Berechnung.
enum InterpretationDepth { compact, detailed, professional }

class InterpretationSection {
  const InterpretationSection({required this.title, required this.body, this.subtitle});
  final String title;
  final String body;
  final String? subtitle;
}

class RadixInterpretation {
  RadixInterpretation({required this.depth, required List<InterpretationSection> sections})
      : sections = List.unmodifiable(sections);
  final InterpretationDepth depth;
  final List<InterpretationSection> sections;
}

/// Reine Domain-Logik: interpretiert ausschließlich bereits berechnete Daten.
class RadixInterpreter {
  const RadixInterpreter();

  static const _signs = ['Widder','Stier','Zwillinge','Krebs','Löwe','Jungfrau','Waage','Skorpion','Schütze','Steinbock','Wassermann','Fische'];
  static const _qualities = [
    'initiativ, direkt und auf Aufbruch ausgerichtet','beständig, sinnlich und sicherheitsorientiert',
    'beweglich, neugierig und kommunikativ','empfindsam, beschützend und verwurzelnd',
    'warmherzig, schöpferisch und ausdrucksstark','analytisch, sorgfältig und praktisch',
    'ausgleichend, verbindend und begegnungsorientiert','intensiv, forschend und wandlungsorientiert',
    'offen, suchend und auf Erweiterung bedacht','zielorientiert, verantwortungsbewusst und strukturiert',
    'eigenständig, ideenreich und zukunftsorientiert','intuitiv, mitfühlend und empfänglich',
  ];
  static const _elements = ['Feuer','Erde','Luft','Wasser','Feuer','Erde','Luft','Wasser','Feuer','Erde','Luft','Wasser'];
  static const _modalities = [
    'kardinal','fix','beweglich','kardinal','fix','beweglich',
    'kardinal','fix','beweglich','kardinal','fix','beweglich',
  ];
  // Traditional domicile rulers; modern co-rulers are intentionally excluded.
  static const _traditionalRulers = [
    'mars', 'venus', 'mercury', 'moon', 'sun', 'mercury',
    'venus', 'mars', 'jupiter', 'saturn', 'saturn', 'jupiter',
  ];
  // Traditional essential dignities for the seven classical planets.
  // Each planet has one or two domicile signs; exaltation stores
  // [sign index, exact degree within that sign].
  static const _domicileSigns = <String, List<int>>{
    'sun': [4],
    'moon': [3],
    'mercury': [2, 5],
    'venus': [1, 6],
    'mars': [0, 7],
    'jupiter': [8, 11],
    'saturn': [9, 10],
  };
  static const _exaltations = <String, List<int>>{
    'sun': [0, 19],
    'moon': [1, 3],
    'mercury': [5, 15],
    'venus': [11, 27],
    'mars': [9, 28],
    'jupiter': [3, 15],
    'saturn': [6, 21],
  };
  static const _classicalBodies = {
    'sun','moon','mercury','venus','mars',
    'jupiter','saturn','uranus','neptune','pluto',
  };
  static const _houses = [
    'Auftreten und persönliche Anfänge','Werte, Besitz und Selbstwert','Denken, Lernen und Austausch',
    'Wurzeln, Herkunft und Zuhause','Kreativität, Freude und Selbstausdruck','Alltag, Routinen und Arbeit',
    'Partnerschaft und Begegnung','Vertrauen, geteilte Ressourcen und Wandlung',
    'Horizonterweiterung und Sinnsuche','Berufung und öffentliche Rolle','Freundschaften und Zukunftsideen',
    'Rückzug und innere Prozesse',
  ];
  static const _roles = <String,String>{
    'sun':'Identität, Lebenskraft und bewusste Selbstentfaltung',
    'moon':'Gefühlswelt, Bedürfnisse und Geborgenheit',
    'mercury':'Denken, Lernen, Sprache und Austausch',
    'venus':'Zuneigung, Werte, Genuss und Beziehungsgestaltung',
    'mars':'Antrieb, Durchsetzung, Mut und Konfliktverhalten',
    'jupiter':'Wachstum, Sinnsuche und Weltanschauung',
    'saturn':'Verantwortung, Grenzen, Ausdauer und Reifung',
    'uranus':'Freiheit, Erneuerung und Unabhängigkeit',
    'neptune':'Vorstellungskraft, Sehnsucht und Sensibilität',
    'pluto':'Tiefe, Kontrollthemen und innere Wandlung',
    'north_node_mean':'Entwicklungsrichtung und neue Erfahrungen',
    'north_node_true':'Entwicklungsrichtung und neue Erfahrungen',
    'lilith_mean':'Unangepasste Bedürfnisse und Autonomie',
    'lilith_osculating':'Unangepasste Bedürfnisse und Autonomie',
  };

  RadixInterpretation interpret(ChartCalculationResult chart, {InterpretationDepth depth = InterpretationDepth.detailed}) {
    if (!chart.isValid) return RadixInterpretation(depth: depth, sections: const []);
    final sections = <InterpretationSection>[];
    final sun = _find(chart, 'sun');
    final moon = _find(chart, 'moon');
    final asc = chart.ascendantLongitudeDegrees;

    if (depth == InterpretationDepth.compact) {
      final roots = _personalOpening(chart);
      if (roots != null) sections.add(roots);
      final lines = <String>[];
      if (sun != null) lines.add('Die Sonne ' + _signPhrase(sun.longitudeDegrees) + ' beleuchtet symbolisch Identität, Lebenskraft und bewusste Selbstentfaltung.');
      if (moon != null) lines.add('Der Mond ' + _signPhrase(moon.longitudeDegrees) + ' lenkt den Blick auf Gefühlswelt, Bedürfnisse und Geborgenheit.');
      if (asc != null) lines.add('Der Aszendent ' + _signPhrase(asc) + ' ergänzt das Bild um Auftreten und den ersten Zugang zu neuen Situationen.');
      if (lines.isNotEmpty) {
        sections.add(InterpretationSection(
          title: 'Dein erster Überblick',
          subtitle: 'Die drei persönlichen Grundpfeiler',
          body: lines.join('\n\n'),
        ));
      }
      final compactSynthesis = _coreSynthesis(chart, sun, moon, asc, depth);
      if (compactSynthesis != null) {
        sections.add(InterpretationSection(
          title: 'Was deine Konstellation verbindet',
          subtitle: 'Mögliche Muster, Spannungsfelder und Entwicklungschancen',
          body: compactSynthesis,
        ));
      }

      if (chart.aspects.isNotEmpty) {
        // Compact highlights should show the geometrically closest aspects,
        // not whichever aspects happen to arrive first in the calculation list.
        final highlightedAspects = chart.aspects.toList()
          ..sort((a, b) => a.orbDegrees.compareTo(b.orbDegrees));
        sections.add(InterpretationSection(
          title: 'Auffällige Verbindungen',
          subtitle: 'Die drei engsten berechneten Hauptaspekte',
          body: highlightedAspects
              .take(3)
              .map((aspect) => _aspectText(aspect, chart))
              .join('\n\n'),
        ));
      }
      final outlook = _personalClosing(chart, sun, moon, asc);
      if (outlook != null) sections.add(outlook);
    } else {
      if (sun != null || moon != null || asc != null) {
        final parts = <String>[];
        if (sun != null) parts.add(_luminary('Sonne', sun, 'Identität, Lebenskraft und bewusste Selbstentfaltung'));
        if (moon != null) parts.add(_luminary('Mond', moon, 'Gefühlswelt, Bedürfnisse und Geborgenheit'));
        if (asc != null) {
          final i = _signIndex(asc);
          var text = 'Der Aszendent im Zeichen ' + _signs[i] + ' beschreibt symbolisch, wie ein Mensch auf neue Situationen zugeht und zunächst auf andere wirken kann. Das Zeichen wird mit einer ' + _qualities[i] + ' Grundhaltung verbunden.';
          if (depth == InterpretationDepth.professional) text += ' Für eine vertiefte Einordnung müssen zusätzlich Herrscherplanet, dessen Zeichen- und Hausstellung sowie die übrigen Faktoren betrachtet werden.';
          parts.add(text);
        }
        sections.add(InterpretationSection(title: 'Persönliche Grundsignatur', subtitle: 'Sonne, Mond und Aszendent', body: parts.join('\n\n')));
        if (asc != null) {
          final rulerSection = _ascendantRulerInterpretation(chart, asc, depth);
          if (rulerSection != null) sections.add(rulerSection);
        }
        final synthesis = _coreSynthesis(chart, sun, moon, asc, depth);
        if (synthesis != null) {
          sections.add(InterpretationSection(
            title: 'Das Zusammenspiel deiner Grundpfeiler',
            subtitle: 'Eine zusammenhängende Deutung von Sonne, Mond und Aszendent',
            body: synthesis,
          ));
        }
      }

      final positions = chart.positions.where((p) =>
          _roles.containsKey(p.bodyId) &&
          p.bodyId != 'north_node_mean' &&
          p.bodyId != 'north_node_true'
        ).toList()
        ..sort((a,b) => _order(a.bodyId).compareTo(_order(b.bodyId)));
      for (final p in positions) {
        final i = _signIndex(p.longitudeDegrees);
        final house = _houseOf(p.longitudeDegrees, chart.houseCuspsDegrees);
        final title = _factorName(p.bodyId) + ' im ' + _signs[i] + (house == null ? '' : ' · Haus ' + house.toString());
        final mediumPlanet = depth == InterpretationDepth.detailed &&
            _classicalBodies.contains(p.bodyId);
        var body = mediumPlanet
            ? _mediumPlanetMeaning(p, i, house)
            : _positionMeaning(p.bodyId, _signs[i], _qualities[i]);
        if (!mediumPlanet) {
          body += ' Das Element ' + _elements[i] + ' gibt der Symbolik eine zusätzliche Färbung.';
          if (house != null) body += ' Im ' + house.toString() + '. Haus richtet sich dieser Themenbereich besonders auf ' + _houses[house - 1] + '.';
        }
        if (p.isRetrograde) body += ' Die Position ist als rückläufig markiert; astrologisch wird dies häufig als stärker nach innen gerichtete oder überprüfende Ausdrucksweise gelesen.';
        final relationshipContext = _factorRelationshipContext(p, chart, positions, depth);
        if (relationshipContext != null) body += '\n\n' + relationshipContext;
        if (depth == InterpretationDepth.professional) {
          body += '\n\nPersönliche Reflexionsfrage: ' + _reflectionPrompt(p.bodyId);
        }
        sections.add(InterpretationSection(title: title, subtitle: _roles[p.bodyId], body: body));
      }
      // Chart-wide house and dispositor themes follow the individual factor
      // chapters so readers first meet the planets before their connections.
      final recurringThemes = _recurringThemesSynthesis(chart, positions, depth);
      if (recurringThemes != null) sections.add(recurringThemes);
      final houseRulers = _houseRulerSynthesis(chart, positions, depth);
      if (houseRulers != null) sections.add(houseRulers);
      final northNode = _find(chart, 'north_node_mean') ?? _find(chart, 'north_node_true');
      if (northNode != null) {
        final southLongitude = (northNode.longitudeDegrees + 180) % 360;
        final northHouse = _houseOf(northNode.longitudeDegrees, chart.houseCuspsDegrees);
        final southHouse = _houseOf(southLongitude, chart.houseCuspsDegrees);
        final method = northNode.bodyId == 'north_node_mean'
            ? 'Mittlerer nördlicher Mondknoten'
            : 'Wahrer nördlicher Mondknoten';
        final southLine = 'Südlicher Mondknoten: ' + _sign(southLongitude) +
            (southHouse == null ? '' : ' · Haus ' + southHouse.toString());
        final northLine = method + ': ' + _sign(northNode.longitudeDegrees) +
            (northHouse == null ? '' : ' · Haus ' + northHouse.toString());
        sections.add(InterpretationSection(
          title: 'Mondknotenachse',
          subtitle: 'Gegenüberliegende Punkte · ' + (northNode.bodyId == 'north_node_mean' ? 'mittlere' : 'wahre') + ' Berechnung',
          body: northLine + '\n' + southLine +
              '\n\nDie Mondknoten sind die Schnittpunkte der Mondbahn mit der Ekliptik. In der astrologischen Symbolik wird der nördliche Knoten oft mit neuen Erfahrungen und Entwicklungsschritten verbunden, der südliche mit vertrauten Mustern und bereits verfügbaren Fähigkeiten. Beide Pole gehören zusammen: Es geht nicht darum, eine Seite abzuwerten, sondern um ein bewusstes Gleichgewicht. Diese Deutung beschreibt keine festgelegte Lebensaufgabe und kein Schicksal.' +
              (depth == InterpretationDepth.professional
                  ? '\n\nDie Achse wird aus dem tatsächlich gelieferten nördlichen Knoten und seinem geometrisch gegenüberliegenden Punkt gebildet. Ein südlicher Knoten wird nicht als unabhängige Ephemeridenposition vorausgesetzt.'
                  : ''),
        ));
      }
      final balancePositions = positions
          .where((position) => _classicalBodies.contains(position.bodyId))
          .toList();
      if (balancePositions.isNotEmpty) {
        final elementCounts = <String, int>{
          'Feuer': 0, 'Erde': 0, 'Luft': 0, 'Wasser': 0,
        };
        final modalityCounts = <String, int>{
          'kardinal': 0, 'fix': 0, 'beweglich': 0,
        };
        for (final position in balancePositions) {
          final signIndex = _signIndex(position.longitudeDegrees);
          elementCounts[_elements[signIndex]] =
              elementCounts[_elements[signIndex]]! + 1;
          modalityCounts[_modalities[signIndex]] =
              modalityCounts[_modalities[signIndex]]! + 1;
        }
        final elementText = elementCounts.entries
            .map((entry) => entry.key + ': ' + entry.value.toString())
            .join(' · ');
        final modalityText = modalityCounts.entries
            .map((entry) => entry.key + ': ' + entry.value.toString())
            .join(' · ');
        final maxElement = elementCounts.values.reduce((a, b) => a > b ? a : b);
        final leadingElements = elementCounts.entries
            .where((entry) => entry.value == maxElement && maxElement > 0)
            .map((entry) => entry.key)
            .toList();
        final emphasis = leadingElements.length == 1
            ? ' Am stärksten vertreten ist das Element ' +
                leadingElements.single +
                '.'
            : ' Es zeigt sich keine eindeutige Elementdominanz.';
        var balanceBody = 'Für diese Übersicht werden nur die vorhandenen '
            'Positionen der zehn klassischen Planeten berücksichtigt; '
            'Mondknoten und Lilith fließen nicht in die Zählung ein. '
            'Elementverteilung: ' + elementText +
            '. Modalitäten: ' + modalityText + '.' + emphasis +
            ' Die Verteilung beschreibt astrologische Symbolschwerpunkte, '
            'keine messbaren Eigenschaften oder festen Persönlichkeitsmerkmale.';
        if (depth == InterpretationDepth.professional) {
          balanceBody += '\n\nDie Elementebene wird traditionell mit '
              'Ausdrucks- und Erfahrungsweisen verbunden; die Modalität '
              'beschreibt eher, wie ein Impuls beginnt, stabilisiert oder '
              'verändert wird. Aussagekräftig wird diese Betrachtung erst '
              'im Zusammenspiel mit Zeichen, Häusern, Herrschern und Aspekten.';
        }
        sections.add(InterpretationSection(
          title: 'Elemente und Modalitäten',
          subtitle: balancePositions.length.toString() +
              ' berücksichtigte Planetenpositionen',
          body: balanceBody,
        ));
      }
      final dignityLines = <String>[];
      for (final position in positions) {
        final dignity = _essentialDignity(position);
        if (dignity != null) {
          dignityLines.add(_bodyName(position.bodyId) + ' (' +
              _sign(position.longitudeDegrees) + '): ' + dignity);
        }
      }
      if (dignityLines.isNotEmpty) {
        sections.add(InterpretationSection(
          title: 'Wesentliche Würden und Schwächen',
          subtitle: 'Traditionelle Domizile, Erhöhungen und Gegenzeichen',
          body: dignityLines.join('\n\n') +
              (depth == InterpretationDepth.professional
                  ? '\n\nDiese erste Würdentabelle verwendet ausschließlich '
                      'die sieben klassischen Planeten und traditionelle '
                      'Zeichenwürden. Begriffe wie Domizil, Exil, Erhöhung und '
                      'Fall beschreiben eine historische astrologische '
                      'Bewertungstradition; sie sind keine Messung realer '
                      'Stärke oder Schwäche. Weitere Würdensysteme wie Triplizität, '
                      'Term und Dekanat sind hier noch nicht berücksichtigt.'
                  : '\n\nDie Einordnung folgt den traditionellen '
                      'Zeichenwürden der sieben klassischen Planeten.')
        ));
      }
      final rulershipLines = <String>[];
      for (final position in positions) {
        final chain = _dispositorChain(position, positions);
        if (chain.isNotEmpty) {
          rulershipLines.add(_bodyName(position.bodyId) + ' im Zeichen ' +
              _sign(position.longitudeDegrees) + ': ' + chain);
        }
      }
      if (rulershipLines.isNotEmpty) {
        final body = rulershipLines.join('\n\n') +
            (depth == InterpretationDepth.professional
                ? '\n\nDie Zuordnung folgt den traditionellen Zeichenherrschern. '
                    'Moderne Mitherrscher der äußeren Planeten werden hier bewusst '
                    'nicht mit den klassischen Herrschern vermischt. Eine '
                    'Dispositorenkette ist eine symbolische Verknüpfung, '
                    'keine objektive Kausalität oder Rangordnung.'
                : '\n\nDie Zeichenherrscher sind nach traditioneller Zuordnung '
                    'angegeben. Die Ketten sind symbolische Verknüpfungen.');
        sections.add(InterpretationSection(
          title: 'Zeichenherrscher und Dispositoren',
          subtitle: 'Traditionelle Herrscherzuordnung',
          body: body,
        ));
      }
      if (chart.aspects.isNotEmpty) {
        sections.add(InterpretationSection(
          title: 'Aspekte und innere Dynamik',
          subtitle: chart.aspects.length.toString() + ' berechnete Hauptaspekte',
          body: chart.aspects.map((aspect) => _aspectText(aspect, chart)).join('\n\n') +
              (depth == InterpretationDepth.professional
                  ? '\n\nDie Aspektdeutungen verbinden die tatsächlichen Zeichen- und – sofern vollständig berechnet – Hausstellungen der beteiligten Faktoren. Die Symbolik beschreibt mögliche Dynamiken, keine festgelegten Ereignisse.'
                  : ''),
        ));
      }
      // Medium: one readable cross-layer interpretation. Professional:
      // technical network and cross-layer relationship sections.
      if (depth == InterpretationDepth.detailed) {
        final mediumSynthesis = _mediumWholeChartSynthesis(chart, positions);
        if (mediumSynthesis != null) sections.add(mediumSynthesis);
      } else if (depth == InterpretationDepth.professional) {
        final networkSynthesis = _networkSynthesis(chart);
        if (networkSynthesis != null) sections.add(networkSynthesis);
        final wholeChartSynthesis = _wholeChartSynthesis(chart, positions);
        if (wholeChartSynthesis != null) sections.add(wholeChartSynthesis);
      }
      final patterns = const AspectPatternDetector().detect(chart.positions);
      if (patterns.isNotEmpty) {
        final patternLines = patterns.map((pattern) {
          final names = pattern.bodyIds.map(_bodyName).join(', ');
          return pattern.name + ' (' + names + '): ' + pattern.description;
        }).join('\n\n');
        sections.add(InterpretationSection(
          title: 'Aspektfiguren',
          subtitle: patterns.length.toString() + ' geometrisch erkannte Figuren',
          body: patternLines +
              '\n\nDie Erkennung verwendet enge Standardorbes und tatsächliche ekliptikale Positionen. Aspektfiguren sind symbolische Deutungsmuster; sie sind keine objektiven Aussagen oder Vorhersagen.',
        ));
      }
      final lots = const ClassicalLotCalculator().calculate(chart);
      if (lots != null) {
        String lotText(ClassicalLot lot) =>
            lot.name + ': ' + _sign(lot.longitudeDegrees) +
            ' bei ' + lot.longitudeDegrees.toStringAsFixed(2) +
            '° · Haus ' + lot.house.toString();
        final sectText = lots.sect == Sect.day ? 'Taghoroskop' : 'Nachthoroskop';
        sections.add(InterpretationSection(
          title: 'Klassische Lots',
          subtitle: sectText + ' · Sonne in Haus ' + lots.sunHouse.toString(),
          body: lotText(lots.fortune) + '\n\n' +
              lotText(lots.spirit) +
              '\n\nDie Tag-/Nachtzuordnung erfolgt anhand der berechneten Sonnenposition und der gelieferten Hausspitzen. ' +
              (lots.sect == Sect.day
                  ? 'Beim Taghoroskop wird der Glückspunkt aus Aszendent + Mond − Sonne und der Geistpunkt aus Aszendent + Sonne − Mond berechnet.'
                  : 'Beim Nachthoroskop wird der Glückspunkt aus Aszendent + Sonne − Mond und der Geistpunkt aus Aszendent + Mond − Sonne berechnet.') +
              ' Die Lots sind traditionelle symbolische Punkte, keine Himmelskörper und keine wissenschaftlichen Messgrößen.',
        ));
      }
    }
    sections.add(InterpretationSection(
      title: 'Einordnung',
      body: depth == InterpretationDepth.professional
          ? 'Diese Auswertung verwendet ausschließlich die im Radix-Ergebnis vorhandenen Positionen, den Aszendenten, gelieferte Hausspitzen und berechnete Hauptaspekte. Nicht vorhandene Faktoren werden nicht ergänzt. Astrologie ist eine symbolische Deutungstradition und keine wissenschaftlich gesicherte Persönlichkeitsdiagnose oder Vorhersage. Einzelne Konstellationen sind stets im Gesamtzusammenhang zu lesen.'
          : 'Astrologische Deutungen sind symbolische Anregungen zur Selbstreflexion, keine wissenschaftlich gesicherten Aussagen oder festen Vorhersagen. Nicht berechnete Faktoren werden bewusst ausgelassen.',
    ));
    return RadixInterpretation(depth: depth, sections: sections);
  }

  String _factorName(String id) => switch (id) {
    'lilith_mean' => 'Schwarze Mond-Lilith (mittlere)',
    'lilith_osculating' => 'Schwarze Mond-Lilith (wahre/osculierende)',
    _ => _bodyName(id),
  };

  String _reflectionPrompt(String bodyId) => switch (bodyId) {
    'sun' => 'Wo möchtest du deine eigene Richtung deutlicher zeigen, statt dich nur an äußeren Erwartungen auszurichten?',
    'moon' => 'Welche Bedürfnisse geben dir wirklich Geborgenheit, und wie kannst du ihnen im Alltag mehr Raum geben?',
    'mercury' => 'Bei welchen Themen hilft dir ein offenes Gespräch weiter, und wann brauchst du erst Zeit zum Sortieren?',
    'venus' => 'Welche Werte möchtest du in Beziehungen und Entscheidungen sichtbar leben, statt es allen recht zu machen?',
    'mars' => 'Wofür lohnt es sich, deine Energie entschlossen einzusetzen, und wo wäre ein bewusster Schritt zurück hilfreicher?',
    'jupiter' => 'Welche Überzeugung erweitert deinen Horizont, und wo könnte eine neue Perspektive deine Sicht ergänzen?',
    'saturn' => 'Welche Verantwortung stärkt dich langfristig, und welche Last musst du nicht allein tragen?',
    'uranus' => 'In welchem Lebensbereich brauchst du mehr Freiraum, um eine eigene und stimmige Lösung zu finden?',
    'neptune' => 'Wo ist deine Intuition eine hilfreiche Orientierung, und woran erkennst du, ob Wunsch und Wirklichkeit auseinandergehen?',
    'pluto' => 'Wo würde Vertrauen in Veränderung mehr ermöglichen als der Versuch, alles kontrollieren zu müssen?',
    'lilith_mean' || 'lilith_osculating' => 'Wo möchtest du deine Grenzen und Bedürfnisse ernst nehmen, auch wenn sie nicht den Erwartungen anderer entsprechen?',
    _ => 'Wie zeigt sich dieses Thema in deinem Alltag, und welche bewusste Entscheidung könnte dir dabei guttun?',
  };

  /// Die mittlere Ebene erklärt das Thema im tatsächlich berechneten
  /// Lebensfeld. Zeichen, Haus und Planet stehen nicht als drei unabhängige
  /// Definitionsbausteine nebeneinander.
  String _mediumPlanetMeaning(CelestialPosition position, int signIndex, int? house) {
    final sign = _signs[signIndex];
    final quality = _qualities[signIndex];
    final houseTopic = house == null ? null : _houses[house - 1];
    final opening = switch (position.bodyId) {
      'sun' => 'Wofür möchtest du stehen, wenn du nicht nur auf Erwartungen reagierst?',
      'moon' => 'Was gibt dir Halt, wenn sich um dich herum etwas verändert?',
      'mercury' => 'Wie bringst du deine Gedanken so zur Sprache, dass andere dich wirklich verstehen können?',
      'venus' => 'Woran erkennst du, was dir selbst wertvoll ist, unabhängig vom Urteil anderer?',
      'mars' => 'Welche Impulse verdienen deine Kraft, und wann hilft dir ein Moment Abstand?',
      'jupiter' => 'Wo eröffnet Zuversicht eine neue Perspektive, ohne dass du dich übernehmen musst?',
      'saturn' => 'Welche Grenzen geben dir Halt, und welche Verantwortung kannst du bewusst teilen?',
      'uranus' => 'Wo lohnt es sich, einen vertrauten Weg neu zu denken?',
      'neptune' => 'Wann bereichert dich Vorstellungskraft, und wann brauchst du mehr Klarheit?',
      'pluto' => 'Wo könnte ein bewusster Wandel mehr bewirken als das Festhalten am Vertrauten?',
      _ => 'Was möchtest du in diesem Lebensbereich bewusster gestalten?',
    };
    final application = switch (position.bodyId) {
      'sun' => 'Hier geht es darum, eine eigene Richtung zu finden und sie sichtbar zu leben.',
      'moon' => 'Hier dürfen persönliche Bedürfnisse und das Gefühl von Sicherheit besondere Beachtung finden.',
      'mercury' => 'Hier können Fragen, Gespräche und Lernen helfen, unterschiedliche Sichtweisen zu verbinden.',
      'venus' => 'Hier kannst du entdecken, wie Nähe, Freude und deine persönlichen Werte zusammengehören.',
      'mars' => 'Hier kann Entschlossenheit etwas bewegen, wenn du zugleich auf deine Grenzen achtest.',
      'jupiter' => 'Hier kann sich Wachstum durch neue Erfahrungen, Sinnsuche oder einen großzügigeren Blick entfalten.',
      'saturn' => 'Hier könnten Geduld, verlässliche Strukturen und realistische Schritte besonders wertvoll sein.',
      'uranus' => 'Hier können Freiraum und ungewohnte Lösungen neue Handlungsmöglichkeiten eröffnen.',
      'neptune' => 'Hier lohnt es sich, Inspiration mit überprüfbaren Eindrücken zu verbinden.',
      'pluto' => 'Hier können Vertrauen, Selbstbestimmung und ein veränderter Umgang mit Kontrolle im Mittelpunkt stehen.',
      _ => 'Hier lädt die Konstellation zu einer persönlichen Auseinandersetzung ein.',
    };
    final signContext = switch (position.bodyId) {
      'sun' => 'Die Sonne im Zeichen $sign macht eine Selbstentfaltung vorstellbar, die $quality sein kann.',
      'moon' => 'Der Mond im Zeichen $sign verbindet emotionale Bedürfnisse mit einer Reaktionsweise, die als $quality beschrieben wird.',
      'mercury' => 'Merkur im Zeichen $sign deutet symbolisch darauf hin, dass Denken und Austausch $quality gestaltet werden können.',
      'venus' => 'Mit Venus im Zeichen $sign können Begegnungen und Entscheidungen $quality erlebt werden.',
      'mars' => 'Mars im Zeichen $sign zeigt symbolisch eine Art des Handelns, die $quality sein kann.',
      'jupiter' => 'Jupiter im Zeichen $sign beschreibt eine Weise, neue Horizonte zu erkunden, die $quality sein kann.',
      'saturn' => 'Saturn im Zeichen $sign regt dazu an, mit Verantwortung und Grenzen $quality umzugehen.',
      'uranus' => 'Uranus im Zeichen $sign beschreibt einen möglichen Umgang mit Veränderungen, der $quality sein kann.',
      'neptune' => 'Mit Neptun im Zeichen $sign kann die eigene Vorstellungskraft $quality zum Ausdruck kommen.',
      'pluto' => 'Pluto im Zeichen $sign stellt Wandlungsprozesse symbolisch in einen Zusammenhang, der $quality sein kann.',
      _ => '${_bodyName(position.bodyId)} steht im Zeichen $sign.',
    };
    return '$opening $signContext' +
        (houseTopic == null
            ? ''
            : ' Im $house. Haus – $houseTopic – erhält dieses Thema '
                'einen konkreten Lebensbezug. $application');
  }

  String _positionMeaning(String id, String sign, String quality) {
    if (id == 'lilith_mean' || id == 'lilith_osculating') {
      final method = id == 'lilith_mean'
          ? 'Die mittlere Mond-Lilith glättet die Bewegung des Mondapogäums.'
          : 'Die wahre/osculierende Mond-Lilith folgt dem momentanen oskulierenden Mondapogäum und kann stärker schwanken.';
      return method + ' In der astrologischen Symbolik steht Lilith für Autonomie, Grenzen, nicht angepasste Bedürfnisse und Themen, bei denen ein Mensch sich nicht vereinnahmen lassen möchte. Im Zeichen ' +
          sign + ' kann sich dieses Motiv auf eine ' + quality +
          ' Weise zeigen. Das ist eine Einladung zur Reflexion, keine Diagnose und kein Urteil über die Persönlichkeit. Schwarze Mond-Lilith ist kein Planet und nicht identisch mit dem Asteroiden 1181 Lilith.';
    }
    final personalMeaning = switch (id) {
      'mercury' => 'Du nimmst Informationen auf, ordnest Eindrücke und findest deinen eigenen Zugang, Gedanken auszudrücken. In manchen Situationen hilft es dir, erst zu sortieren und dann zu sprechen.',
      'venus' => 'In Beziehungen und bei persönlichen Entscheidungen zeigt sich, was dir wirklich wertvoll ist. Du darfst darauf achten, ob du aus echter Zuneigung handelst oder eher versuchst, Erwartungen zu erfüllen.',
      'mars' => 'Wenn dir etwas wichtig ist, brauchst du einen Weg, deinen Willen und deine Energie konstruktiv einzusetzen. Beobachte, wann Entschlossenheit dich voranbringt und wann aus Druck unnötige Reibung entsteht.',
      'jupiter' => 'Du entwickelst dich besonders dort weiter, wo du deinen Horizont erweitern und einen Sinn in dem erkennen kannst, was du tust. Hilfreich ist, Zuversicht mit einem realistischen Blick zu verbinden.',
      'saturn' => 'Bei diesem Thema wächst Vertrauen oft Schritt für Schritt. Du kannst lernen, Verantwortung zu übernehmen, ohne dir dabei mehr aufzubürden, als tatsächlich zu dir gehört.',
      'uranus' => 'Du brauchst bei diesem Thema wahrscheinlich Freiraum, eigene Lösungen zu finden. Veränderung kann befreiend wirken, wenn sie nicht nur aus dem Wunsch entsteht, Einschränkungen möglichst schnell hinter dir zu lassen.',
      'neptune' => 'Deine Vorstellungskraft und Empfänglichkeit können dir einen feinen Zugang zu diesem Lebensbereich geben. Gleichzeitig hilft es, Wünsche und tatsächliche Gegebenheiten immer wieder auseinanderzuhalten.',
      'pluto' => 'In diesem Lebensbereich können Fragen von Vertrauen, Kontrolle und Veränderung eine größere Tiefe bekommen. Du musst nicht alles festhalten; manchmal entsteht Stärke gerade dadurch, dass du einen Wandel bewusst zulässt.',
      _ => 'Dieses Thema kann auf eine sehr persönliche Weise Teil deiner Entwicklung werden.',
    };
    return personalMeaning + ' Im Zeichen ' + sign +
        ' erhält dieses Thema eine ' + quality +
        ' Grundfärbung. Welche Seite davon in deinem Leben sichtbar wird, hängt auch von Hausstellung, Aspekten und dem Zusammenspiel mit den übrigen Faktoren ab.';
  }

  InterpretationSection? _ascendantRulerInterpretation(
    ChartCalculationResult chart,
    double ascendant,
    InterpretationDepth depth,
  ) {
    final ascSignIndex = _signIndex(ascendant);
    final rulerId = _traditionalRulers[ascSignIndex];
    final ruler = _find(chart, rulerId);
    final rulerName = _bodyName(rulerId);
    final ascSign = _signs[ascSignIndex];
    if (ruler == null) {
      return InterpretationSection(
        title: 'Herrscher des Aszendenten',
        subtitle: 'Traditioneller Herrscher von ' + ascSign,
        body: 'Der Aszendent steht im Zeichen ' + ascSign +
            '. Sein traditioneller Herrscher ist ' + rulerName +
            '. Dessen Position ist im vorliegenden Berechnungsergebnis nicht enthalten; '
            'deshalb werden Zeichen, Hausstellung und Aspekte des Herrschers '
            'hier nicht ergänzt oder vermutet.',
      );
    }
    final rulerSign = _sign(ruler.longitudeDegrees);
    final house = _houseOf(ruler.longitudeDegrees, chart.houseCuspsDegrees);
    final rulerAspects = chart.aspects.where((aspect) =>
        aspect.firstBodyId == rulerId || aspect.secondBodyId == rulerId).toList();
    if (depth == InterpretationDepth.detailed) {
      final ordered = rulerAspects.toList()
        ..sort((a, b) => a.orbDegrees.compareTo(b.orbDegrees));
      final nearest = ordered.isEmpty ? null : ordered.first;
      final partner = nearest == null
          ? null
          : nearest.firstBodyId == rulerId
              ? nearest.secondBodyId
              : nearest.firstBodyId;
      final body = 'Der Aszendent im Zeichen $ascSign weist auf die Art hin, '
          'wie du neuen Situationen begegnest. Sein traditioneller Herrscher ist '
          '$rulerName im Zeichen $rulerSign' +
          (house == null ? '.' : ' und im $house. Haus.') +
          (house == null
              ? ''
              : ' Dadurch bekommt dein Auftreten im Lebensbereich '
                  '${_houses[house - 1]} eine besondere Verbindung zu '
                  '${_roles[rulerId] ?? rulerName}.') +
          (nearest == null || partner == null
              ? ''
              : ' Die geometrisch engste berechnete Verbindung des Herrschers '
                  'führt über ${nearest.aspect.displayName} zu ${_bodyName(partner)}. '
                  'Sie ergänzt die Frage, wie du diesen ersten Zugang gestaltest.') +
          (ruler.isRetrograde
              ? ' Die rückläufige Stellung lädt dazu ein, eigene Impulse bewusst zu überprüfen.'
              : '');
      return InterpretationSection(
        title: 'Herrscher des Aszendenten',
        subtitle: rulerName + ' · ' + ascSign,
        body: body,
      );
    }
    final aspectText = rulerAspects.isEmpty
        ? 'Im gelieferten Aspektbestand ist kein Hauptaspekt dieses Herrschers ausgewiesen.'
        : 'Zu den berechneten Hauptaspekten gehören: ' +
            rulerAspects.map((aspect) => _aspectText(aspect, chart)).join(' ');
    var body = 'Der Aszendent steht im Zeichen ' + ascSign +
        '. Sein traditioneller Herrscher ist ' + rulerName +
        ', der im Zeichen ' + rulerSign +
        (house == null ? '' : ' und im ' + house.toString() + '. Haus') +
        ' steht. In der astrologischen Deutung wird dieser Planet als wichtiger '
        'Schlüssel dafür betrachtet, wie sich die Themen des Aszendenten entfalten. ' +
        'Sein Zeichen beschreibt die symbolische Ausdrucksweise';
    if (house != null) body += ', sein Haus den Lebensbereich, in dem diese Themen besonders sichtbar werden können';
    body += '. ' + aspectText;
    if (ruler.isRetrograde) {
      body += ' Der Herrscher ist rückläufig markiert; traditionell-symbolisch '
          'kann dies als stärker prüfende oder nach innen gerichtete Verarbeitung gelesen werden.';
    }
    body += ' Diese Zuordnung ist ein Deutungsansatz und keine feste Aussage über Persönlichkeit oder Lebensweg.';
    return InterpretationSection(
      title: 'Herrscher des Aszendenten',
      subtitle: rulerName + ' · ' + ascSign,
      body: body,
    );
  }

  String? _coreSynthesis(
    ChartCalculationResult chart,
    CelestialPosition? sun,
    CelestialPosition? moon,
    double? ascendant,
    InterpretationDepth depth,
  ) {
    if (sun == null || moon == null || ascendant == null) return null;

    final sunIndex = _signIndex(sun.longitudeDegrees);
    final moonIndex = _signIndex(moon.longitudeDegrees);
    final ascIndex = _signIndex(ascendant);
    final sunElement = _elements[sunIndex];
    final moonElement = _elements[moonIndex];
    final ascElement = _elements[ascIndex];
    final sunHouse = _houseOf(sun.longitudeDegrees, chart.houseCuspsDegrees);
    final moonHouse = _houseOf(moon.longitudeDegrees, chart.houseCuspsDegrees);

    if (depth == InterpretationDepth.detailed) {
      final relationship = sunElement == moonElement
          ? 'Sonne im Zeichen ${_signs[sunIndex]} und Mond im Zeichen '
              '${_signs[moonIndex]} gehören beide zum Element ${sunElement.toLowerCase()}. '
              'Deine bewusste Ausrichtung und deine emotionalen Bedürfnisse haben '
              'damit eine ähnliche symbolische Grundfärbung. Das kann es erleichtern, '
              'beide Seiten miteinander in Einklang zu bringen.'
          : 'Sonne im Zeichen ${_signs[sunIndex]} und Mond im Zeichen '
              '${_signs[moonIndex]} gehören unterschiedlichen Elementen an '
              '(${sunElement.toLowerCase()} und ${moonElement.toLowerCase()}). '
              'Was du bewusst erreichen möchtest, muss deshalb nicht immer genau '
              'dem entsprechen, was dir emotional guttut. Darin liegt kein Fehler, '
              'sondern eine Aufgabe: Beide Bedürfnisse wahrzunehmen und einen '
              'passenden Ausgleich zu finden.';
      final ascendantText = ascElement == sunElement
          ? 'Der Aszendent im Zeichen ${_signs[ascIndex]} teilt das Element '
              'deiner Sonne. Die Art, wie du auf Neues zugehst, kann deine '
              'bewusste Ausrichtung dadurch gut nach außen tragen.'
          : 'Der Aszendent im Zeichen ${_signs[ascIndex]} bringt mit dem '
              'Element ${ascElement.toLowerCase()} eine weitere Färbung hinein. '
              'Dein erster Eindruck und dein inneres Erleben müssen deshalb '
              'nicht immer deckungsgleich sein.';
      return relationship + ' ' + ascendantText +
          '\n\nEntscheidend ist das Zusammenspiel: Keine dieser drei Seiten '
          'muss für sich allein stehen. Die Deutung beschreibt mögliche '
          'Erfahrungsweisen, keine festgelegten Eigenschaften.';
    }

    if (depth != InterpretationDepth.compact) {
      final technical = <String>[
        'Die Sonne steht im Zeichen ${_signs[sunIndex]} (Element ${sunElement.toLowerCase()}) und beschreibt in der astrologischen Systematik Identität, Vitalität und bewusste Ausrichtung. Der Mond steht im Zeichen ${_signs[moonIndex]} (Element ${moonElement.toLowerCase()}) und wird den emotionalen Bedürfnissen und unbewussten Reaktionsmustern zugeordnet. Der Aszendent liegt im Zeichen ${_signs[ascIndex]} (Element ${ascElement.toLowerCase()}) und kennzeichnet die Schnittstelle zwischen Horoskop und unmittelbarer Umwelt.',
        sunElement == moonElement
            ? 'Sonne und Mond sind demselben Element zugeordnet. Innerhalb der Symbolsprache weist dies auf eine elementare Übereinstimmung zwischen bewusster Ausrichtung und emotionaler Disposition hin.'
            : 'Sonne und Mond gehören unterschiedlichen Elementen an (${sunElement.toLowerCase()} und ${moonElement.toLowerCase()}). Die Kombination beschreibt eine mögliche Spannung zwischen bewusster Zielorientierung und emotionaler Bedürfnislage.',
        'Der Aszendent ergänzt diese Konstellation durch das Element ${ascElement.toLowerCase()}. Damit entsteht eine dreiteilige Grundstruktur aus Identitätsprinzip, emotionaler Disposition und äußerer Orientierung.',
      ];
      final houseNotes = <String>[];
      if (sunHouse != null) {
        houseNotes.add('Sonne in Haus ${sunHouse}: Zuordnung zum Lebensbereich ${_houses[sunHouse - 1]}.');
      }
      if (moonHouse != null) {
        houseNotes.add('Mond in Haus ${moonHouse}: Zuordnung emotionaler Themen zum Lebensbereich ${_houses[moonHouse - 1]}.');
      }
      if (houseNotes.isNotEmpty) {
        technical.add('Häuserbezug: ${houseNotes.join(' ')}');
      }
      final luminaryAspects = chart.aspects.where((aspect) =>
          aspect.firstBodyId == 'sun' || aspect.secondBodyId == 'sun' ||
          aspect.firstBodyId == 'moon' || aspect.secondBodyId == 'moon');
      if (luminaryAspects.isNotEmpty) {
        technical.add('Relevante Aspekte zu den Lichtern:\n' +
            luminaryAspects.map((aspect) => _aspectText(aspect, chart)).join('\n'));
      }
      if (depth == InterpretationDepth.professional) {
        technical.add('Fachliche Einordnung: Die Aussagen beschreiben symbolische Zuordnungen. Ihre Gewichtung ergibt sich erst aus Zeichen, Häusern, Herrscherstellungen und Aspektverbindungen im Gesamtradix; einzelne Faktoren sind nicht isoliert als Persönlichkeitsurteil zu lesen.');
      }
      return technical.join('\n\n');
    }

    final relationship = sunElement == moonElement
        ? 'Deine Sonne im Zeichen ${_signs[sunIndex]} und dein Mond im Zeichen '
            '${_signs[moonIndex]} gehören beide zum Element ${sunElement.toLowerCase()}. '
            'Das kann dir helfen, bewusste Ziele und emotionale Bedürfnisse '
            'aus einer ähnlichen inneren Richtung heraus zu erleben. '
            'Du musst deshalb nicht immer im Einklang mit dir sein; aber '
            'beide Ebenen können sich gegenseitig verständlicher machen.'
        : 'Deine Sonne im Zeichen ${_signs[sunIndex]} und dein Mond im Zeichen '
            '${_signs[moonIndex]} stehen in unterschiedlichen Elementen '
            '(${sunElement.toLowerCase()} und ${moonElement.toLowerCase()}). '
            'Hier treffen zwei verschiedene Bedürfnisse aufeinander: '
            'Was dich bewusst antreibt, muss nicht automatisch das sein, '
            'was dir emotional Sicherheit gibt. Du könntest manchmal merken, '
            'dass du etwas erreichen möchtest und gleichzeitig mehr Ruhe, '
            'Nähe oder Zeit brauchst, als du dir zunächst zugestehst. '
            'Diese Spannung muss kein Widerspruch sein – sie kann dir helfen, '
            'beide Seiten bewusster miteinander abzustimmen.';

    final ascendantText = ascElement == sunElement
        ? 'Dein Aszendent bringt ebenfalls das Element ${ascElement.toLowerCase()} '
            'ein. Dadurch kann deine erste Reaktion auf Neues die bewusste '
            'Ausrichtung deiner Sonne auf natürliche Weise unterstützen.'
        : 'Dein Aszendent ergänzt das Bild durch das Element '
            '${ascElement.toLowerCase()}. Was andere zuerst an dir wahrnehmen, '
            'muss deshalb nicht immer zeigen, was dich innerlich bewegt. '
            'Du darfst dir erlauben, nach außen anders aufzutreten, als du '
            'dich in deinem Inneren gerade fühlst.';

    final houseNotes = <String>[];
    if (sunHouse != null) {
      houseNotes.add('Deine Sonne steht im ${sunHouse}. Haus und lenkt den '
          'Blick damit besonders auf ${_houses[sunHouse - 1]}.');
    }
    if (moonHouse != null) {
      houseNotes.add('Dein Mond steht im ${moonHouse}. Haus. Emotionale '
          'Sicherheit und persönliche Bedürfnisse sind dadurch besonders '
          'mit dem Bereich ${_houses[moonHouse - 1]} verbunden.');
    }
    final houseText = houseNotes.isEmpty
        ? ''
        : '\n\nAuch die Häuser geben dieser Grundsignatur einen konkreten '
            'Lebensbezug: ' + houseNotes.join(' ');

    final relevantAspects = chart.aspects.where((aspect) {
      final pair = {aspect.firstBodyId, aspect.secondBodyId};
      return pair.contains('sun') || pair.contains('moon');
    }).toList();
    final aspectInsights = <String>[];
    for (final aspect in relevantAspects) {
      final hasSun = aspect.firstBodyId == 'sun' || aspect.secondBodyId == 'sun';
      final hasMoon = aspect.firstBodyId == 'moon' || aspect.secondBodyId == 'moon';
      final otherId = hasSun || hasMoon
          ? (aspect.firstBodyId == 'sun' || aspect.firstBodyId == 'moon'
              ? aspect.secondBodyId
              : aspect.firstBodyId)
          : aspect.firstBodyId;
      final isTension = aspect.aspect == MajorAspect.square ||
          aspect.aspect == MajorAspect.opposition;

      if (hasSun && hasMoon) {
        final luminaryLink = aspect.aspect == MajorAspect.opposition
            ? 'stehen sich in deinem Radix gegenüber'
            : aspect.aspect == MajorAspect.conjunction
                ? 'sind in deinem Radix eng miteinander verbunden'
                : 'bilden in deinem Radix ' + aspect.aspect.displayName;
        aspectInsights.add(
          'Sonne und Mond ' + luminaryLink + '. Das kann '
          'einen inneren Wechsel zwischen dem Wunsch, deinen eigenen Weg zu '
          'gehen, und dem Bedürfnis nach unmittelbarer emotionaler Resonanz '
          'beschreiben. Vielleicht kennst du Situationen, in denen du genau '
          'weißt, was du erreichen möchtest, aber erst spüren musst, ob es '
          'sich auch innerlich richtig anfühlt. Beides verdient Platz: Du '
          'musst dich nicht zwischen Selbstständigkeit und Nähe entscheiden.',
        );
      } else if (otherId == 'saturn' && hasMoon && isTension) {
        aspectInsights.add(
          'Der Kontakt zwischen Mond und Saturn berührt in deiner Deutung '
          'Verantwortung, Grenzen und hohe Ansprüche. Vielleicht hast du '
          'manchmal das Gefühl, auch dann funktionieren zu müssen, wenn du '
          'eigentlich Rückhalt oder Erholung brauchst. Es könnte sein, dass '
          'du gelernt hast, Gefühle erst einmal zurückzustellen und vieles '
          'mit dir selbst auszumachen. Eine wichtige Entwicklungschance liegt '
          'darin, Erholung nicht erst dann zuzulassen, wenn alles erledigt ist, '
          'und Unterstützung anzunehmen, ohne sie dir erst verdienen zu müssen.',
        );
      } else if (otherId == 'jupiter' && isTension && hasSun) {
        aspectInsights.add(
          'Deine Sonne steht in Spannung zu Jupiter. Große Ziele, Zuversicht '
          'und der Wunsch, Möglichkeiten auszuschöpfen, können dich weit '
          'tragen. Zugleich könnte es passieren, dass du dir mehr vornimmst, '
          'als auf Dauer gut für dich ist. Eine hilfreiche Frage wäre: '
          'Welche Ziele fühlen sich wirklich nach deinen eigenen an – und '
          'wo entsteht Druck, noch mehr leisten oder erreichen zu müssen?',
        );
      } else if (otherId == 'jupiter' && isTension && hasMoon) {
        aspectInsights.add(
          'Auch dein Mond steht in Spannung zu Jupiter. Gefühle können '
          'dadurch manchmal größer werden, als die Situation es zunächst '
          'vermuten lässt: Hoffnung, Begeisterung oder Enttäuschung nehmen '
          'möglicherweise viel Raum ein. Vielleicht hilft dir, nicht jede '
          'Stimmung sofort in eine große Entscheidung zu verwandeln, sondern '
          'ihr erst einmal zuzuhören.',
        );
      } else if (otherId == 'pluto' && hasMoon && isTension) {
        aspectInsights.add(
          'Der Kontakt zwischen Mond und Pluto führt in der Symbolik tief '
          'liegende Gefühle, Vertrauen und das Bedürfnis nach innerer '
          'Sicherheit zusammen. Es könnte sein, dass du Stimmungen sehr '
          'intensiv wahrnimmst oder erst dann loslassen kannst, wenn du '
          'wirklich verstanden hast, was dahintersteckt. Nähe und Vertrauen '
          'dürfen wachsen; du musst nicht alles kontrollieren, um dich '
          'geschützt zu fühlen.',
        );
      } else if (otherId == 'lilith' && hasSun && isTension) {
        aspectInsights.add(
          'Die Verbindung von Sonne und Lilith berührt die Frage, wie viel '
          'Raum du deinen eigenen, vielleicht unbequemen Bedürfnissen gibst. '
          'Möglicherweise möchtest du dazugehören und zugleich nicht das '
          'Gefühl haben, dich dafür verbiegen zu müssen. Ein wichtiger '
          'Entwicklungsschritt kann sein, deine Eigenständigkeit nicht erst '
          'dann zu zeigen, wenn sich innerlich schon Widerstand aufgebaut hat.',
        );
      } else {
        final personalTheme = _roles[otherId] ?? _bodyName(otherId);
        final luminary = hasSun
            ? 'deiner bewussten Ausrichtung'
            : 'deiner emotionalen Bedürfnisse';
        switch (aspect.aspect) {
          case MajorAspect.square:
          case MajorAspect.opposition:
            aspectInsights.add(
              'Der Kontakt zu ' + _bodyName(otherId) +
              ' kann Spannung zwischen ' + luminary + ' und dem Thema ' +
              personalTheme + ' sichtbar machen. Vielleicht erlebst du das '
              'als inneres Hin und Her. Statt eine Seite sofort zu '
              'unterdrücken, kann es helfen, beide Bedürfnisse ernst zu '
              'nehmen und bewusst auszubalancieren.',
            );
          case MajorAspect.conjunction:
            aspectInsights.add(
              'Der enge Kontakt zu ' + _bodyName(otherId) +
              ' verbindet ' + luminary + ' stark mit ' + personalTheme +
              '. Das Thema kann dadurch besonders viel Gewicht bekommen. '
              'Hilfreich ist, wahrzunehmen, welcher Anteil gerade spricht '
              'und was du in diesem Moment wirklich brauchst.',
            );
          case MajorAspect.sextile:
          case MajorAspect.trine:
            aspectInsights.add(
              'Der unterstützende Kontakt zu ' + _bodyName(otherId) +
              ' kann einen leichteren Zugang eröffnen, ' + luminary +
              ' mit ' + personalTheme + ' zu verbinden. Diese Stärke '
              'entfaltet sich besonders dann, wenn du sie im Alltag bewusst nutzt.',
            );
        }
      }
    }
    final dynamicText = aspectInsights.isEmpty
        ? 'In den berechneten Hauptaspekten gibt es keine zusätzliche '
            'Verbindung zu Sonne oder Mond, die diese Grundsignatur weiter '
            'zuspitzt. Der Schwerpunkt liegt deshalb auf dem Zusammenspiel '
            'der beschriebenen Element- und Häuserbezüge.'
        : aspectInsights.join('\n\n');
    final reflection = depth == InterpretationDepth.professional
        ? 'Für eine vollständige astrologische Einordnung müssen zusätzlich '
            'die Herrscher der Zeichen, die konkreten Aspekte und ihre '
            'wechselseitigen Verbindungen betrachtet werden. Die hier '
            'beschriebene Dynamik ist deshalb ein persönlicher Ausgangspunkt, '
            'kein abschließendes Urteil über dich.'
        : 'Eine Entwicklungschance liegt nicht darin, eine Seite deiner '
            'Persönlichkeit loszuwerden. Es geht darum, die unterschiedlichen '
            'Bedürfnisse früher zu erkennen und bewusster miteinander '
            'abzustimmen.';

    return relationship + ' ' + ascendantText +
        houseText + '\n\n' + dynamicText + '\n\n' + reflection;
  }

  InterpretationSection? _personalOpening(
    ChartCalculationResult chart,
  ) {
    final fourthHouse = chart.positions
        .where((position) =>
            _houseOf(position.longitudeDegrees, chart.houseCuspsDegrees) == 4)
        .toList();
    if (fourthHouse.isEmpty) return null;
    final names = fourthHouse
        .map((position) => _bodyName(position.bodyId))
        .join(', ');
    final paragraphs = <String>[
      'Im vierten Haus stehen in deinem Radix tatsächlich $names. Damit '
          'rücken Herkunft, Familie, Zuhause und persönliche Wurzeln in den '
          'symbolischen Fokus. Welche dieser Themen sich in deinem Leben '
          'wiederfinden, kannst nur du selbst beurteilen.',
    ];
    return InterpretationSection(
      title: 'Ein Blick auf deine Wurzeln',
      subtitle: 'Herkunft, Geborgenheit und das, was dich geprägt haben könnte',
      body: paragraphs.join('\n\n'),
    );
  }

  InterpretationSection? _personalClosing(
    ChartCalculationResult chart,
    CelestialPosition? sun,
    CelestialPosition? moon,
    double? ascendant,
  ) {
    if (sun == null && moon == null && ascendant == null) return null;
    final paragraphs = <String>[];
    final saturnContact = chart.aspects.any((aspect) {
      final pair = {aspect.firstBodyId, aspect.secondBodyId};
      return pair.contains('saturn') &&
          (pair.contains('sun') || pair.contains('moon')) &&
          (aspect.aspect == MajorAspect.square ||
              aspect.aspect == MajorAspect.opposition);
    });
    if (saturnContact) {
      paragraphs.add(
        'Eine deiner möglichen Entwicklungsaufgaben liegt darin, nicht '
        'jeden Anspruch allein erfüllen zu müssen. Stärke darf auch bedeuten, '
        'Grenzen zu setzen, Hilfe anzunehmen und dir rechtzeitig Ruhe zu gönnen.',
      );
    }
    if (ascendant != null) {
      paragraphs.add(
        'Vielleicht besteht ein wichtiger Schritt für dich darin, deinem '
        'eigenen Tempo zu vertrauen und immer wieder zu prüfen, ob der Weg, '
        'den du nach außen gehst, sich auch innerlich richtig anfühlt.',
      );
    }
    paragraphs.add(
      'Nimm diese Deutung nicht als Urteil über deine Vergangenheit oder '
      'als Vorschrift für deine Zukunft. Vielleicht findest du darin aber '
      'einen Gedanken, der dich begleitet: Du darfst aus dem, was dich geprägt '
      'hat, Kraft schöpfen – und trotzdem selbst entscheiden, was du daraus '
      'für deinen weiteren Weg machen möchtest.',
    );
    return InterpretationSection(
      title: 'Dein Weg nach vorn',
      subtitle: 'Was du mitnehmen und worauf du dich ausrichten kannst',
      body: paragraphs.join('\n\n'),
    );
  }

  String _luminary(String name, CelestialPosition p, String theme) {
    final i = _signIndex(p.longitudeDegrees);
    final element = _elements[i];
    final personalNote = name == 'Sonne'
        ? switch (element) {
            'Feuer' => 'Du schöpfst häufig Kraft daraus, selbst Initiative zu ergreifen und deinem Leben eine eigene Richtung zu geben.',
            'Erde' => 'Du kannst besonders dann Vertrauen in deinen Weg entwickeln, wenn aus deinen Vorhaben etwas Verlässliches und Greifbares entsteht.',
            'Luft' => 'Austausch, neue Gedanken und die Möglichkeit, Zusammenhänge zu verstehen, können wesentlich dazu beitragen, dass du dich lebendig und wirksam fühlst.',
            _ => 'Du orientierst dich stark daran, ob dein Weg innerlich stimmig ist und ob das, was du tust, eine persönliche Bedeutung für dich hat.',
          }
        : switch (element) {
            'Feuer' => 'Emotional kann es dir guttun, Bedürfnisse unmittelbar auszudrücken und nicht zu lange zurückzuhalten, was dich bewegt.',
            'Erde' => 'Sicherheit entsteht für dich möglicherweise besonders durch Verlässlichkeit, vertraute Abläufe und Menschen, auf deren Wort du bauen kannst.',
            'Luft' => 'Du verarbeitest Gefühle womöglich leichter, wenn du sie in Worte fassen, einordnen und mit jemandem offen besprechen kannst.',
            _ => 'Du nimmst Stimmungen und Zwischentöne möglicherweise sehr fein wahr; deshalb sind emotionale Klarheit und geschützte Rückzugsräume wichtig.',
          };
    return name + ' im Zeichen ' + _signs[i] +
        ': Diese Stellung verbindet ' + theme + ' mit einer Ausdrucksweise, die als ' +
        _qualities[i] + ' beschrieben wird. ' + personalNote +
        ' Das ist eine mögliche Lesart deiner Anlage, keine Festlegung darauf, wie du sein musst.';
  }

  String? _essentialDignity(CelestialPosition position) {
    final domiciles = _domicileSigns[position.bodyId];
    final exaltation = _exaltations[position.bodyId];
    if (domiciles == null || exaltation == null) return null;
    final signIndex = _signIndex(position.longitudeDegrees);
    final exaltationSign = exaltation[0];
    final fall = (exaltationSign + 6) % 12;
    final localDegree = position.longitudeDegrees % 30;
    final parts = <String>[];
    if (domiciles.contains(signIndex)) parts.add('im Domizil');
    if (domiciles.any((domicile) => signIndex == (domicile + 6) % 12)) {
      parts.add('im Exil (Gegenzeichen des Domizils)');
    }
    if (signIndex == exaltationSign) {
      final nearExactDegree = (localDegree - exaltation[1]).abs() < 0.5;
      parts.add('in Erhöhung' +
          (nearExactDegree ? ' nahe dem exakten Erhöhungsgrad' : ''));
    }
    if (signIndex == fall) parts.add('im Fall (Gegenzeichen der Erhöhung)');
    return parts.isEmpty ? null : parts.join(' und ');
  }

  /// Follows the traditional ruler of each house cusp to its actual natal
  /// house, then identifies house topics routed into the same life area.
  /// Uses only supplied cusps and planetary positions; it calculates no chart data.
  InterpretationSection? _houseRulerSynthesis(
    ChartCalculationResult chart,
    List<CelestialPosition> positions,
    InterpretationDepth depth,
  ) {
    if (chart.houseCuspsDegrees.length != 12) return null;
    final byId = <String, CelestialPosition>{
      for (final position in positions)
        if (_classicalBodies.contains(position.bodyId))
          position.bodyId: position,
    };
    final routedToHouse = <int, List<int>>{};
    final lines = <String>[];
    for (var index = 0; index < 12; index++) {
      final houseNumber = index + 1;
      final cusp = chart.houseCuspsDegrees[index];
      final sign = _sign(cusp);
      final rulerId = _traditionalRulers[_signIndex(cusp)];
      final ruler = byId[rulerId];
      if (ruler == null) continue;
      final destinationHouse =
          _houseOf(ruler.longitudeDegrees, chart.houseCuspsDegrees);
      final destination = destinationHouse == null
          ? ''
          : ' und steht im $destinationHouse. Haus';
      lines.add(depth == InterpretationDepth.detailed
          ? 'Haus $houseNumber (' + _houses[index] + ') · ' + sign +
              ': ' + _bodyName(rulerId) + ' steht im Zeichen ' +
              _sign(ruler.longitudeDegrees) +
              (destinationHouse == null
                  ? '.'
                  : destinationHouse == houseNumber
                      ? ', im selben Haus.'
                      : ' und im $destinationHouse. Haus (' +
                          _houses[destinationHouse - 1] + ').')
          : 'Haus $houseNumber (' + _houses[index] + ') beginnt im Zeichen ' +
              sign + '. Sein traditioneller Herrscher ' + _bodyName(rulerId) +
              ' steht im Zeichen ' + _sign(ruler.longitudeDegrees) +
              destination + '. Das verknüpft die Themen dieses Hauses symbolisch ' +
              'mit den Angelegenheiten des Hauses, in dem sein Herrscher steht.');
      if (destinationHouse != null) {
        routedToHouse.putIfAbsent(destinationHouse, () => <int>[]).add(houseNumber);
      }
    }

    final convergences = routedToHouse.entries
        .where((entry) => entry.value.length >= 2)
        .toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final entry in convergences) {
      final sources = entry.value.map((house) => 'Haus ' + house.toString()).join(' und ');
      lines.add(
        'Mehrere Hausbereiche – ' + sources +
        ' – führen über ihre jeweiligen traditionellen Herrscher in das ' +
        entry.key.toString() + '. Haus (' + _houses[entry.key - 1] +
        '). Dieses Haus wird dadurch zu einem gemeinsamen Zielpunkt der ' +
        'betreffenden Herrscherwege. Die Verbindung beschreibt eine ' +
        'astrologische Themenverknüpfung, keine festgelegte Ereigniskette.',
      );
    }
    if (lines.isEmpty) return null;
    return InterpretationSection(
      title: 'Herrscher der zwölf Häuser',
      subtitle: 'Welche Lebensbereiche über ihre Herrscher miteinander verbunden sind',
      body: lines.join('\n\n') +
          '\n\nDie Zuordnung verwendet die traditionellen Zeichenherrscher ' +
          'der Hausspitzen und deren tatsächlich vorhandene Positionen. ' +
          'Fehlende Herrscherpositionen werden ausgelassen. Die Hausstellung ' +
          'eines Herrschers ist eine symbolische Verknüpfung, keine Kausalbehauptung.',
    );
  }

  /// Finds recurring house emphases and shared paths through traditional
  /// dispositors using only the positions and house cusps already in the chart.
  InterpretationSection? _recurringThemesSynthesis(
    ChartCalculationResult chart,
    List<CelestialPosition> positions,
    InterpretationDepth depth,
  ) {
    final classical = positions
        .where((position) => _classicalBodies.contains(position.bodyId))
        .toList()
      ..sort((a, b) => _order(a.bodyId).compareTo(_order(b.bodyId)));
    if (classical.length < 2) return null;

    final paragraphs = <String>[];
    if (chart.houseCuspsDegrees.length == 12) {
      final byHouse = <int, List<CelestialPosition>>{};
      for (final position in classical) {
        final house = _houseOf(position.longitudeDegrees, chart.houseCuspsDegrees);
        if (house != null) byHouse.putIfAbsent(house, () => []).add(position);
      }
      final concentrations = byHouse.entries
          .where((item) => item.value.length >= 2)
          .toList()
        ..sort((a, b) {
          final count = b.value.length.compareTo(a.value.length);
          return count != 0 ? count : a.key.compareTo(b.key);
        });
      for (final item in concentrations) {
        final names = item.value.map((position) => _bodyName(position.bodyId)).join(', ');
        paragraphs.add(
          'Ein wiederkehrender Lebensbereich ist das ' + item.key.toString() +
          '. Haus (' + _houses[item.key - 1] + '): Hier stehen ' + names +
          '. Mehrere klassische Planeten bündeln ihre Themen damit im selben ' +
          'Lebensfeld. Das ist ein Schwerpunkt der Radix-Struktur, keine ' +
          'Aussage darüber, dass dort zwangsläufig bestimmte Ereignisse eintreten.',
        );
      }
    }

    final byId = <String, CelestialPosition>{
      for (final position in classical) position.bodyId: position,
    };
    final routedThrough = <String, Set<String>>{};
    final routeDescriptions = <String, List<String>>{};
    for (final start in classical) {
      final visited = <String>{start.bodyId};
      var current = start;
      final route = <String>[];
      for (var depth = 0; depth < 7; depth++) {
        final rulerId = _traditionalRulers[_signIndex(current.longitudeDegrees)];
        final ruler = byId[rulerId];
        if (ruler == null) break;
        route.add(rulerId);
        routedThrough.putIfAbsent(rulerId, () => <String>{}).add(start.bodyId);
        if (!visited.add(rulerId)) break;
        current = ruler;
      }
      routeDescriptions[start.bodyId] = route;
    }

    final convergences = routedThrough.entries
        .where((item) => item.value.length >= 2)
        .toList()
      ..sort((a, b) {
        final count = b.value.length.compareTo(a.value.length);
        return count != 0 ? count : _order(a.key).compareTo(_order(b.key));
      });
    for (final convergence in convergences) {
      final ruler = byId[convergence.key]!;
      final sources = convergence.value.toList()
        ..sort((a, b) => _order(a).compareTo(_order(b)));
      final paths = sources.map((sourceId) {
        final route = routeDescriptions[sourceId] ?? const <String>[];
        final names = <String>[sourceId, ...route].map(_bodyName).join(' → ');
        return _bodyName(sourceId) + ': ' + names;
      }).join('; ');
      final rulerHouse = _houseOf(ruler.longitudeDegrees, chart.houseCuspsDegrees);
      paragraphs.add(
        'Mehrere Dispositorenwege führen zu ' + _bodyName(convergence.key) +
        ' im Zeichen ' + _sign(ruler.longitudeDegrees) +
        (rulerHouse == null ? '' : ', Haus ' + rulerHouse.toString()) +
        '. Betroffen sind ' + sources.map(_bodyName).join(', ') +
        (depth == InterpretationDepth.detailed
            ? '. Die Themen dieser Planeten treffen sich symbolisch in ' +
                (_roles[convergence.key] ?? _bodyName(convergence.key)) + '.'
            : '. Die vorhandenen Wege lauten: ' + paths +
                '. Damit laufen unterschiedliche Planetenthemen in der traditionellen ' +
                'Herrscherlogik über denselben Faktor zusammen. Seine Zeichenstellung ' +
                'und seine tatsächlich vorhandenen Aspekte sind deshalb ein gemeinsamer ' +
                'Deutungsknoten dieser Themen.'),
      );
    }

    if (chart.houseCuspsDegrees.length == 12) {
      final housesByRuler = <String, List<int>>{};
      for (var index = 0; index < chart.houseCuspsDegrees.length; index++) {
        final rulerId =
            _traditionalRulers[_signIndex(chart.houseCuspsDegrees[index])];
        housesByRuler.putIfAbsent(rulerId, () => <int>[]).add(index + 1);
      }
      final sharedHouseRulers = housesByRuler.entries
          .where((entry) => entry.value.length >= 2 && byId.containsKey(entry.key))
          .toList()
        ..sort((a, b) => _order(a.key).compareTo(_order(b.key)));
      for (final entry in sharedHouseRulers) {
        final ruler = byId[entry.key]!;
        final rulerHouse =
            _houseOf(ruler.longitudeDegrees, chart.houseCuspsDegrees);
        final houseNames = entry.value.map((house) =>
            'Haus $house (' + _houses[house - 1] + ')').join(' und ');
        paragraphs.add(
          'Der traditionelle Herrscher ' + _bodyName(entry.key) +
          ' verbindet mehrere Hausbereiche: ' + houseNames + '. ' +
          'Der Herrscher selbst steht im Zeichen ' +
          _sign(ruler.longitudeDegrees) +
          (rulerHouse == null ? '' : ' und im ' + rulerHouse.toString() + '. Haus') +
          '. Damit werden diese Lebensfelder in der traditionellen ' +
          'Herrscherlogik über denselben Planeten miteinander verknüpft. ' +
          'Seine tatsächlichen Aspekte und seine eigene Dispositorstellung ' +
          'geben dieser Verbindung ihren konkreten Radix-Kontext.',
        );
      }
    }

    if (paragraphs.isEmpty) return null;
    return InterpretationSection(
      title: 'Wiederkehrende Themen und Dispositor-Verbindungen',
      subtitle: 'Gemeinsame Lebensbereiche und zusammenlaufende Herrscherwege',
      body: paragraphs.join('\n\n') +
          '\n\nDiese Zusammenfassung berücksichtigt nur die vorhandenen ' +
          'Positionen klassischer Planeten, die tatsächlich gelieferten zwölf ' +
          'Hausspitzen und traditionelle Zeichenherrscher. Fehlt eine benötigte ' +
          'Herrscherposition, wird der betreffende Weg nicht weitergeführt. ' +
          'Die Verbindungen sind astrologische Strukturhinweise, keine ' +
          'Kausalbehauptungen oder Vorhersagen.',
    );
  }

  String _dispositorChain(
    CelestialPosition start,
    List<CelestialPosition> positions,
  ) {
    final byId = <String, CelestialPosition>{
      for (final position in positions) position.bodyId: position,
    };
    final visited = <String>{start.bodyId};
    final parts = <String>[];
    var current = start;
    for (var depth = 0; depth < 6; depth++) {
      final rulerId = _traditionalRulers[_signIndex(current.longitudeDegrees)];
      final rulerPosition = byId[rulerId];
      if (rulerPosition == null) {
        parts.add('Herrscher ' + _bodyName(rulerId) +
            ' (Position nicht im Ergebnis vorhanden)');
        break;
      }
      parts.add('Herrscher ' + _bodyName(rulerId) +
          ' im Zeichen ' + _sign(rulerPosition.longitudeDegrees));
      if (!visited.add(rulerId)) {
        parts.add('(Kreislauf schließt sich)');
        break;
      }
      current = rulerPosition;
    }
    return parts.join(' → ');
  }

  /// Adds only chart relationships that are present in the supplied result.
  /// No aspects or positions are recalculated here.
  String? _factorRelationshipContext(
    CelestialPosition factor,
    ChartCalculationResult chart,
    List<CelestialPosition> positions,
    InterpretationDepth depth,
  ) {
    final relatedAspects = chart.aspects.where((aspect) =>
        aspect.firstBodyId == factor.bodyId ||
        aspect.secondBodyId == factor.bodyId).toList()
      ..sort((a, b) => a.orbDegrees.compareTo(b.orbDegrees));

    if (depth == InterpretationDepth.detailed) {
      if (relatedAspects.isEmpty) return null;
      final close = <String>[];
      final supportive = <String>[];
      final demanding = <String>[];
      for (final aspect in relatedAspects) {
        final otherId = aspect.firstBodyId == factor.bodyId
            ? aspect.secondBodyId
            : aspect.firstBodyId;
        final link = _bodyName(otherId) + ' (' + aspect.aspect.displayName + ')';
        switch (aspect.aspect) {
          case MajorAspect.conjunction:
            close.add(link);
            break;
          case MajorAspect.sextile:
          case MajorAspect.trine:
            supportive.add(link);
            break;
          case MajorAspect.square:
          case MajorAspect.opposition:
            demanding.add(link);
            break;
        }
      }
      final connections = <String>[
        if (close.isNotEmpty)
          'Besonders eng mit diesem Thema verflochten: ' + close.join(', ') + '.',
        if (supportive.isNotEmpty)
          'Unterstützende Anknüpfungspunkte: ' + supportive.join(', ') + '.',
        if (demanding.isNotEmpty)
          'Bewusste Abstimmung mit ' + demanding.join(', ') + ' kann hilfreich sein.',
      ];
      return 'Verbindungen im Horoskop: ' + connections.join(' ');
    }

    final paragraphs = <String>[];
    for (final aspect in relatedAspects) {
      final otherId = aspect.firstBodyId == factor.bodyId
          ? aspect.secondBodyId
          : aspect.firstBodyId;
      final factorTheme = _roles[factor.bodyId] ?? _bodyName(factor.bodyId);
      final otherTheme = _roles[otherId] ?? _bodyName(otherId);
      final otherPosition = _find(chart, otherId);
      final otherHouse = otherPosition == null
          ? null
          : _houseOf(otherPosition.longitudeDegrees, chart.houseCuspsDegrees);
      final otherPlacement = otherPosition == null
          ? ''
          : ' Der Partnerfaktor ' + _bodyName(otherId) + ' steht im Zeichen ' +
              _sign(otherPosition.longitudeDegrees) +
              (otherHouse == null ? '' : ' und im ' + otherHouse.toString() + '. Haus') + '.';
      final relationshipSentence = switch (aspect.aspect) {
        MajorAspect.conjunction => 'Die Themen greifen eng ineinander und können sich gegenseitig färben.',
        MajorAspect.sextile => 'Zwischen beiden Themen besteht ein unterstützendes Potenzial, das bewusste Nutzung begünstigt.',
        MajorAspect.square => 'Beide Themen stellen unterschiedliche Anforderungen und können einen konkreten inneren Spannungsbereich bilden.',
        MajorAspect.trine => 'Beide Themen unterstützen einander und können vergleichsweise leicht zusammenwirken.',
        MajorAspect.opposition => 'Beide Themen bilden eine Polarität, die nach bewusster Abstimmung statt nach einseitiger Entscheidung verlangt.',
      };
      paragraphs.add(
        _bodyName(factor.bodyId) + ' verbindet ' + factorTheme + ' mit ' +
        otherTheme + ' von ' + _bodyName(otherId) + ' durch den Aspekt ' +
        aspect.aspect.displayName + ' (Orb ' +
        aspect.orbDegrees.toStringAsFixed(2) + '°). ' + relationshipSentence +
        otherPlacement,
      );
    }

    final rulerId = _traditionalRulers[_signIndex(factor.longitudeDegrees)];
    final ruler = _find(chart, rulerId);
    if (ruler != null) {
      final rulerHouse = _houseOf(ruler.longitudeDegrees, chart.houseCuspsDegrees);
      paragraphs.add(
        'Der traditionelle Zeichenherrscher von ' + _bodyName(factor.bodyId) +
        ' ist ' + _bodyName(rulerId) + '. Er steht im Zeichen ' +
        _sign(ruler.longitudeDegrees) +
        (rulerHouse == null ? '' : ' und im ' + rulerHouse.toString() + '. Haus') +
        '. Damit ist die Deutung von ' + _bodyName(factor.bodyId) +
        ' symbolisch an die konkrete Stellung seines Herrschers angebunden.',
      );
    }

    final ruledFactors = positions.where((candidate) =>
        candidate.bodyId != factor.bodyId &&
        _classicalBodies.contains(candidate.bodyId) &&
        _traditionalRulers[_signIndex(candidate.longitudeDegrees)] == factor.bodyId)
      .toList()
      ..sort((a, b) => _order(a.bodyId).compareTo(_order(b.bodyId)));
    if (ruledFactors.isNotEmpty) {
      final names = ruledFactors.map((candidate) {
        final house = _houseOf(candidate.longitudeDegrees, chart.houseCuspsDegrees);
        return _bodyName(candidate.bodyId) + ' im ' +
            _sign(candidate.longitudeDegrees) +
            (house == null ? '' : ' und Haus ' + house.toString());
      }).join(', ');
      paragraphs.add(
        _bodyName(factor.bodyId) + ' ist zugleich traditioneller Zeichenherrscher von ' +
        names + '. Diese Faktoren sind über ihre Zeichenstellung symbolisch an ' +
        'die Stellung von ' + _bodyName(factor.bodyId) + ' gebunden; seine ' +
        'Aspekte und sein eigener Dispositor prägen deshalb auch ihre Einordnung mit.',
      );
    }

    if (paragraphs.isEmpty) return null;
    return 'Konkrete Einbindung in dein Radix:\n' + paragraphs.join('\n\n');
  }

  /// Connects factors that participate in multiple independently calculated
  /// aspects. This is a chart-level relationship summary, not a new calculation.
  InterpretationSection? _networkSynthesis(ChartCalculationResult chart) {
    if (chart.aspects.length < 2) return null;

    final connections = <String, Map<String, CalculatedAspect>>{};
    for (final aspect in chart.aspects) {
      connections.putIfAbsent(aspect.firstBodyId, () => {})[aspect.secondBodyId] = aspect;
      connections.putIfAbsent(aspect.secondBodyId, () => {})[aspect.firstBodyId] = aspect;
    }

    final hubs = connections.entries
        .where((entry) => entry.value.length >= 2)
        .toList()
      ..sort((a, b) {
        final degree = b.value.length.compareTo(a.value.length);
        return degree != 0 ? degree : _order(a.key).compareTo(_order(b.key));
      });
    if (hubs.isEmpty) return null;

    String placement(String bodyId) {
      final position = _find(chart, bodyId);
      if (position == null) return '';
      final house = _houseOf(position.longitudeDegrees, chart.houseCuspsDegrees);
      return ' im Zeichen ' + _sign(position.longitudeDegrees) +
          (house == null ? '' : ', Haus ' + house.toString());
    }

    String aspectName(MajorAspect aspect) => switch (aspect) {
      MajorAspect.conjunction => 'Konjunktion',
      MajorAspect.sextile => 'Sextil',
      MajorAspect.square => 'Quadrat',
      MajorAspect.trine => 'Trigon',
      MajorAspect.opposition => 'Opposition',
    };

    bool isSupportive(MajorAspect aspect) =>
        aspect == MajorAspect.sextile || aspect == MajorAspect.trine;
    bool isTension(MajorAspect aspect) =>
        aspect == MajorAspect.square || aspect == MajorAspect.opposition;

    final paragraphs = <String>[];
    for (final hub in hubs) {
      final neighbors = hub.value.entries.toList()
        ..sort((a, b) {
          final orb = a.value.orbDegrees.compareTo(b.value.orbDegrees);
          return orb != 0 ? orb : _order(a.key).compareTo(_order(b.key));
        });
      final links = neighbors.map((entry) {
        final aspect = entry.value;
        return _bodyName(entry.key) + placement(entry.key) +
            ' (' + aspectName(aspect.aspect) +
            ', Orb ' + aspect.orbDegrees.toStringAsFixed(2) + '°)';
      }).join('; ');
      final themes = neighbors
          .map((entry) => _roles[entry.key] ?? _bodyName(entry.key))
          .toSet()
          .join(', ');
      final hubTheme = _roles[hub.key] ?? _bodyName(hub.key);
      final supportiveCount = neighbors.where((entry) => isSupportive(entry.value.aspect)).length;
      final tensionCount = neighbors.where((entry) => isTension(entry.value.aspect)).length;
      final conjunctionCount = neighbors.where((entry) => entry.value.aspect == MajorAspect.conjunction).length;
      final closest = neighbors.first;
      final balance = <String>[];
      if (supportiveCount > 0) {
        balance.add(supportiveCount.toString() + ' unterstützende ' +
            (supportiveCount == 1 ? 'Verbindung' : 'Verbindungen'));
      }
      if (tensionCount > 0) {
        balance.add(tensionCount.toString() + ' Spannungs' +
            (tensionCount == 1 ? 'verbindung' : 'verbindungen'));
      }
      if (conjunctionCount > 0) {
        balance.add(conjunctionCount.toString() + ' enge ' +
            (conjunctionCount == 1 ? 'Verbindung' : 'Verbindungen'));
      }
      final balanceText = balance.isEmpty
          ? 'Die Verbindungen dieses Faktors bestehen aus den aufgeführten Konjunktionen.'
          : 'Im Netzwerk zeigen sich ' + balance.join(' und ') + '.';
      paragraphs.add(
        _bodyName(hub.key) + placement(hub.key) +
        ' ist mehrfach in das Aspektgefüge eingebunden und verbindet damit ' +
        hubTheme + ' mit mehreren Themenfeldern: ' + themes + '. ' +
        'Die konkreten Verbindungen sind: ' + links + '. ' +
        balanceText + ' Die engste Verbindung in dieser Gruppe ist der Kontakt zu ' +
        _bodyName(closest.key) + ' mit ' +
        closest.value.orbDegrees.toStringAsFixed(2) + '° Orb. ' +
        'Das ist eine Aussage über die geometrische Nähe zum exakten Aspekt, ' +
        'nicht über einen objektiv messbaren Einfluss oder eine pauschale Rangordnung. ' +
        'In der Deutung bedeutet das Zusammenspiel: Unterstützende Kontakte können ' +
        'Ressourcen zwischen den Themen zugänglich machen, während Spannungsaspekte ' +
        'unterschiedliche Anforderungen sichtbar halten. Beides gehört zum selben ' +
        'Gesamtbild und sollte nicht getrennt voneinander gelesen werden.',
      );
    }

    return InterpretationSection(
      title: 'Verknüpfte Themenfelder',
      subtitle: 'Horoskopweite Knotenpunkte aus tatsächlich berechneten Aspekten',
      body: paragraphs.join('\n\n') +
          '\n\nDie Übersicht betrachtet Faktoren mit mindestens zwei vorhandenen ' +
          'Aspektverbindungen. Zeichen, Häuser, Aspektarten und Orben stammen aus ' +
          'dem Berechnungsergebnis. Es werden keine zusätzlichen Aspekte oder ' +
          'Positionen ergänzt; die Orb-Reihenfolge beschreibt nur die geometrische Nähe.',
    );
  }


  /// A medium reading connects one actual aspect focus with its life areas
  /// and traditional sign ruler. It does not duplicate the technical aspect
  /// table, invent missing placements or equate aspect count with strength.
  InterpretationSection? _mediumWholeChartSynthesis(
    ChartCalculationResult chart,
    List<CelestialPosition> positions,
  ) {
    final byId = <String, CelestialPosition>{
      for (final p in positions)
        if (_classicalBodies.contains(p.bodyId)) p.bodyId: p,
    };
    final links = <String, List<CalculatedAspect>>{};
    for (final aspect in chart.aspects) {
      if (!byId.containsKey(aspect.firstBodyId) ||
          !byId.containsKey(aspect.secondBodyId)) continue;
      links.putIfAbsent(aspect.firstBodyId, () => []).add(aspect);
      links.putIfAbsent(aspect.secondBodyId, () => []).add(aspect);
    }
    if (links.isEmpty) return null;
    final ordered = links.entries.toList()
      ..sort((a, b) {
        final byCount = b.value.length.compareTo(a.value.length);
        if (byCount != 0) return byCount;
        final aOrb = a.value.map((x) => x.orbDegrees).reduce((x, y) => x < y ? x : y);
        final bOrb = b.value.map((x) => x.orbDegrees).reduce((x, y) => x < y ? x : y);
        final byOrb = aOrb.compareTo(bOrb);
        return byOrb != 0 ? byOrb : _order(a.key).compareTo(_order(b.key));
      });
    final centerId = ordered.first.key;
    final center = byId[centerId]!;
    final centerName = _bodyName(centerId);
    final centerTheme = _roles[centerId] ?? centerName;
    final centerHouse = _houseOf(center.longitudeDegrees, chart.houseCuspsDegrees);
    final related = ordered.first.value.toList()
      ..sort((a, b) {
        final byOrb = a.orbDegrees.compareTo(b.orbDegrees);
        if (byOrb != 0) return byOrb;
        String partner(CalculatedAspect x) =>
            x.firstBodyId == centerId ? x.secondBodyId : x.firstBodyId;
        return _order(partner(a)).compareTo(_order(partner(b)));
      });
    final supportive = <String>{};
    final demanding = <String>{};
    final joined = <String>{};
    for (final aspect in related) {
      final otherId = aspect.firstBodyId == centerId
          ? aspect.secondBodyId : aspect.firstBodyId;
      final other = byId[otherId]!;
      final h = _houseOf(other.longitudeDegrees, chart.houseCuspsDegrees);
      final description = _bodyName(otherId) +
          (h == null ? '' : ' in Haus $h (${_houses[h - 1]})') +
          ' – ' + (_roles[otherId] ?? _bodyName(otherId));
      switch (aspect.aspect) {
        case MajorAspect.sextile:
        case MajorAspect.trine:
          supportive.add(description);
          break;
        case MajorAspect.square:
        case MajorAspect.opposition:
          demanding.add(description);
          break;
        case MajorAspect.conjunction:
          joined.add(description);
          break;
      }
    }
    final paragraphs = <String>[
      '$centerName im Zeichen ${_sign(center.longitudeDegrees)}' +
          (centerHouse == null
              ? ''
              : ', Haus $centerHouse (${_houses[centerHouse - 1]})') +
          ' ist in den berechneten Aspekten ein guter Ausgangspunkt, um '
          '$centerTheme mit anderen Themen deines Horoskops zusammenzulesen.',
      if (supportive.isNotEmpty)
        'Unterstützung kommt symbolisch von ' + supportive.join('; ') +
            '. Diese Fähigkeiten oder Bedürfnisse können dir helfen, '
            'das Thema von $centerName konstruktiv zu gestalten.',
      if (demanding.isNotEmpty)
        'Eine andere Anforderung bringt ' + demanding.join('; ') +
            ' ein. Es lohnt sich, beide Anliegen aufeinander abzustimmen, '
            'statt eines auf Kosten des anderen durchzusetzen.',
      if (joined.isNotEmpty)
        'Eng mit diesem Anliegen verflochten ist ' + joined.join('; ') +
            '. Beobachte, wie Entscheidungen in einem dieser Bereiche '
            'auch die jeweils anderen Themen mitberühren.',
    ];
    final rulerId = _traditionalRulers[_signIndex(center.longitudeDegrees)];
    final ruler = byId[rulerId];
    if (ruler != null && rulerId != centerId) {
      final rulerHouse = _houseOf(ruler.longitudeDegrees, chart.houseCuspsDegrees);
      paragraphs.add(
        'Eine weitere Verbindung ergibt sich aus der traditionellen '
        'Zeichenherrschaft: Der Zeichenherrscher von $centerName ist '
        '${_bodyName(rulerId)} im Zeichen ${_sign(ruler.longitudeDegrees)}' +
        (rulerHouse == null
            ? '.'
            : ', Haus $rulerHouse (${_houses[rulerHouse - 1]}).') +
        ' Damit begegnet das Anliegen von $centerName symbolisch auch '
        '${_roles[rulerId] ?? _bodyName(rulerId)}. Dieser Herrscherbezug '
        'ist eine eigene Verbindung, kein zusätzlich berechneter Aspekt.',
      );
    }
    paragraphs.add(centerHouse == null
        ? 'Welche dieser unterstützenden und herausfordernden Themen erkennst du '
            'in deinem eigenen Erleben wieder?'
        : 'Wenn du an ${_houses[centerHouse - 1]} denkst: Was könnte dir '
            'helfen, diese unterschiedlichen Anliegen gemeinsam zu gestalten?');
    return InterpretationSection(
      title: 'Dein Horoskop im Zusammenhang',
      subtitle: 'Eine persönliche Verbindung von Aspekten und Lebensbereichen',
      body: paragraphs.join('\n\n'),
    );
  }

  /// Connects aspect-network hubs with converging traditional dispositor paths.
  /// This technical synthesis is deliberately professional-only.
  InterpretationSection? _wholeChartSynthesis(
    ChartCalculationResult chart,
    List<CelestialPosition> positions,
  ) {
    final classical = positions
        .where((position) => _classicalBodies.contains(position.bodyId))
        .toList();
    final links = <String, List<CalculatedAspect>>{};
    for (final aspect in chart.aspects) {
      links.putIfAbsent(aspect.firstBodyId, () => []).add(aspect);
      links.putIfAbsent(aspect.secondBodyId, () => []).add(aspect);
    }
    final hubs = links.entries
        .where((entry) => entry.value.length >= 2)
        .map((entry) => entry.key)
        .toSet();

    final byId = <String, CelestialPosition>{
      for (final position in classical) position.bodyId: position,
    };
    final routedThrough = <String, Set<String>>{};
    for (final start in classical) {
      final visited = <String>{start.bodyId};
      var current = start;
      for (var depth = 0; depth < 7; depth++) {
        final rulerId = _traditionalRulers[_signIndex(current.longitudeDegrees)];
        final ruler = byId[rulerId];
        if (ruler == null) break;
        routedThrough.putIfAbsent(rulerId, () => <String>{}).add(start.bodyId);
        if (!visited.add(rulerId)) break;
        current = ruler;
      }
    }
    final convergentRulers = routedThrough.entries
        .where((entry) => entry.value.length >= 2)
        .map((entry) => entry.key)
        .toSet();

    final paragraphs = <String>[];
    final sharedCenters = hubs.intersection(convergentRulers).toList()
      ..sort((a, b) => _order(a).compareTo(_order(b)));
    for (final centerId in sharedCenters) {
      final center = byId[centerId];
      if (center == null) continue;
      final aspects = links[centerId] ?? const <CalculatedAspect>[];
      final aspectPartners = <String>{};
      for (final aspect in aspects) {
        aspectPartners.add(
          aspect.firstBodyId == centerId
              ? aspect.secondBodyId
              : aspect.firstBodyId,
        );
      }
      final partnerNames = aspectPartners.map(_bodyName).join(', ');
      final sources = routedThrough[centerId]!
          .where((source) => source != centerId)
          .toList()
        ..sort((a, b) => _order(a).compareTo(_order(b)));
      final sourceNames = sources.map(_bodyName).join(', ');
      final house = _houseOf(center.longitudeDegrees, chart.houseCuspsDegrees);
      paragraphs.add(
        _bodyName(centerId) + ' bildet einen gemeinsamen Schwerpunkt auf '
        'zwei Ebenen: Der Faktor ist mit ' + partnerNames +
        ' durch mehrere tatsächlich vorhandene Aspektverbindungen in das '
        'Radix-Netz eingebunden und zugleich der traditionelle Dispositor '
        'der Themen von ' + sourceNames + '. ' +
        'Seine Stellung im Zeichen ' + _sign(center.longitudeDegrees) +
        (house == null ? '' : ' und im ' + house.toString() + '. Haus') +
        ' verbindet damit die Aspektbeziehungen und die zusammenlaufenden '
        'Herrscherwege. Für die Gesamtauslegung ist dieser Faktor deshalb '
        'nicht nur ein einzelnes Planetenthema: Seine konkrete Zeichen-, '
        'Haus- und Aspektstellung färbt mehrere miteinander verbundene '
        'Bereiche des Horoskops.',
      );
      if (chart.houseCuspsDegrees.length == 12) {
        final routedHouses = <int>[];
        for (var index = 0; index < 12; index++) {
          final cuspRuler =
              _traditionalRulers[_signIndex(chart.houseCuspsDegrees[index])];
          if (cuspRuler == centerId) routedHouses.add(index + 1);
        }
        if (routedHouses.isNotEmpty) {
          final houseNames = routedHouses
              .map((number) => 'Haus ' + number.toString() +
                  ' (' + _houses[number - 1] + ')')
              .join(', ');
          paragraphs.add(
            'Auch die Häuserherrschaft bindet diesen Schwerpunkt konkret '
            'ein: ' + _bodyName(centerId) + ' ist traditioneller Herrscher von ' +
            houseNames + '. Da derselbe Faktor zugleich die genannten '
            'Aspektverbindungen trägt und mehrere Dispositorwege aufnimmt, '
            'laufen diese Hausbereiche symbolisch in seinem tatsächlichen '
            'Zeichen- und Hausstand zusammen. Das beschreibt eine gemeinsame '
            'Deutungsebene, keine Ursache-Wirkungs-Kette.',
          );
        }
      }
    }

    if (paragraphs.isEmpty) {
      if (hubs.isNotEmpty && convergentRulers.isNotEmpty) {
        final hubNames = hubs.map(_bodyName).join(', ');
        final rulerNames = convergentRulers.map(_bodyName).join(', ');
        paragraphs.add(
          'Das Aspektnetz und die Dispositorwege zeigen beide wiederkehrende '
          'Schwerpunkte, führen in den vorliegenden Daten jedoch nicht zum '
          'selben Faktor zusammen. Die Aspektknoten sind ' + hubNames +
          '; die zusammenlaufenden traditionellen Herrscherwege führen zu ' +
          rulerNames + '. Diese Ebenen sollten gemeinsam gelesen, aber nicht '
          'zu einer direkten Verbindung erklärt werden, die das Radix nicht zeigt.',
        );
      } else {
        return null;
      }
    }

    return InterpretationSection(
      title: 'Gesamtsynthese des Radix',
      subtitle: 'Zusammenführung von Aspektnetz und Dispositorstruktur',
      body: paragraphs.join('\n\n') +
          '\n\nDiese Synthese verbindet nur Faktoren, die sowohl im '
          'gelieferten Aspektgefüge als auch in den nachvollziehbaren '
          'traditionellen Dispositorwegen tatsächlich eine gemeinsame Rolle '
          'spielen. Wo diese Überschneidung fehlt, wird keine Verbindung '
          'behauptet. Die Aussagen sind astrologische Deutungen der '
          'Berechnungsdaten und keine Kausalbehauptungen oder Vorhersagen.',
    );
  }

  String _aspectText(CalculatedAspect aspect, ChartCalculationResult chart) {
    final firstName = _bodyName(aspect.firstBodyId);
    final secondName = _bodyName(aspect.secondBodyId);
    final firstTheme = _roles[aspect.firstBodyId] ?? firstName;
    final secondTheme = _roles[aspect.secondBodyId] ?? secondName;

    String placement(String bodyId) {
      final position = _find(chart, bodyId);
      if (position == null) return '';
      final sign = _sign(position.longitudeDegrees);
      final house = _houseOf(position.longitudeDegrees, chart.houseCuspsDegrees);
      return ' im Zeichen ' + sign +
          (house == null ? '' : ' und im ' + house.toString() + '. Haus');
    }

    final relationship = switch (aspect.aspect) {
      MajorAspect.conjunction =>
        'Beide Funktionen treten eng miteinander auf. ' + firstTheme +
            ' und ' + secondTheme +
            ' können sich deshalb im Erleben gegenseitig färben: Was in einem Bereich geschieht, berührt häufig auch den anderen. Die genaue Wirkung hängt davon ab, wie diese beiden Themen in deinem Leben gelebt werden.',
      MajorAspect.sextile =>
        'Zwischen ' + firstTheme + ' und ' + secondTheme +
            ' lässt sich eine unterstützende Verbindung herstellen. Sie wirkt weniger automatisch als eine Konjunktion: Oft braucht es eine bewusste Entscheidung oder Gelegenheit, damit aus dem Potenzial eine konkrete Stärke wird.',
      MajorAspect.square =>
        'Hier können ' + firstTheme + ' und ' + secondTheme +
            ' unterschiedliche Anforderungen stellen. Wenn du dich stark auf das eine konzentrierst, kann das andere zu kurz kommen. Die Spannung wird besonders hilfreich, wenn du erkennst, welche Bedürfnisse hinter beiden Seiten stehen und einen Umgang findest, der keine davon dauerhaft verdrängt.',
      MajorAspect.trine =>
        'Zwischen ' + firstTheme + ' und ' + secondTheme +
            ' kann ein vergleichsweise natürlicher Zugang entstehen. Das Zusammenspiel fällt möglicherweise leichter und bietet eine Ressource, auf die du zurückgreifen kannst. Gerade das Vertraute verdient Aufmerksamkeit, damit eine Begabung nicht unbewusst ungenutzt bleibt.',
      MajorAspect.opposition =>
        firstTheme + ' und ' + secondTheme +
            ' machen zwei unterschiedliche Pole sichtbar. Je nach Situation kann einmal die eine, dann die andere Seite mehr Raum beanspruchen. Entwicklung entsteht hier nicht dadurch, einen Pol zu besiegen, sondern beide Bedürfnisse wahrzunehmen und einen tragfähigen Ausgleich zu gestalten.',
    };
    final aspectPhrase = switch (aspect.aspect) {
      MajorAspect.conjunction => 'in einer Konjunktion',
      MajorAspect.sextile => 'in einem Sextil',
      MajorAspect.square => 'in einem Quadrat',
      MajorAspect.trine => 'in einem Trigon',
      MajorAspect.opposition => 'in einer Opposition',
    };

    return firstName + placement(aspect.firstBodyId) + ' und ' +
        secondName + placement(aspect.secondBodyId) + ' stehen ' +
        aspectPhrase + ' zueinander (' +
        aspect.orbDegrees.toStringAsFixed(2) + '° Orb). ' +
        relationship;
  }
  int? _houseOf(double longitude, List<double> cusps) {
    if (cusps.length != 12) return null;
    for (var i = 0; i < 12; i++) {
      final span = (cusps[(i + 1) % 12] - cusps[i] + 360) % 360;
      final offset = (longitude - cusps[i] + 360) % 360;
      if (span > 0 && offset < span) return i + 1;
    }
    return null;
  }
  CelestialPosition? _find(ChartCalculationResult c, String id) {
    for (final p in c.positions) { if (p.bodyId == id) return p; }
    return null;
  }
  int _signIndex(double longitude) => (longitude / 30).floor() % 12;
  String _sign(double longitude) => _signs[_signIndex(longitude)];

  String _signPhrase(double longitude) => switch (_signIndex(longitude)) {
    0 => 'im Widder',
    1 => 'im Stier',
    2 => 'in den Zwillingen',
    3 => 'im Krebs',
    4 => 'im Löwen',
    5 => 'in der Jungfrau',
    6 => 'in der Waage',
    7 => 'im Skorpion',
    8 => 'im Schützen',
    9 => 'im Steinbock',
    10 => 'im Wassermann',
    _ => 'in den Fischen',
  };

  int _order(String id) {
    const ids = ['sun','moon','mercury','venus','mars','jupiter','saturn','uranus','neptune','pluto','north_node_mean','north_node_true','lilith_mean','lilith_osculating'];
    final i = ids.indexOf(id); return i < 0 ? 999 : i;
  }
  String _bodyName(String id) => switch (id) {
    'sun'=>'Sonne','moon'=>'Mond','mercury'=>'Merkur','venus'=>'Venus','mars'=>'Mars',
    'jupiter'=>'Jupiter','saturn'=>'Saturn','uranus'=>'Uranus','neptune'=>'Neptun','pluto'=>'Pluto',
    'north_node_mean'=>'Nördlicher Mondknoten (mittel)',
    'north_node_true'=>'Nördlicher Mondknoten (wahr)',
    'lilith_mean'=>'Schwarze Mond-Lilith (mittel)',
    'lilith_osculating'=>'Schwarze Mond-Lilith (osculierend)', _=>id,
  };
}
