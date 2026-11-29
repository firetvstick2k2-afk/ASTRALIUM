import 'package:flutter/material.dart';

import '../domain/astrology/chart_calculation_result.dart';
import '../widgets/radix_preview.dart';

class RadixScreen extends StatelessWidget {
  const RadixScreen({
    super.key,
    this.result,
    this.isApproximateBirthTime = false,
  });

  final ChartCalculationResult? result;
  final bool isApproximateBirthTime;

  @override
  Widget build(BuildContext context) {
    final chart = result != null && result!.isValid ? result : null;
    final calculated = chart != null;
    return Scaffold(
      backgroundColor: const Color(0xFF0B1424),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111D31),
        foregroundColor: const Color(0xFFF2E7D2),
        title: const Text('Dein Radix'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 30),
          children: [
            const Text(
              'DEIN HIMMEL AUF EINEN BLICK',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Color(0xFFC7A66A),
                fontSize: 10,
                letterSpacing: 2,
                fontWeight: FontWeight.w600,
              ),
            ),
            if (isApproximateBirthTime) ...[
              const SizedBox(height: 8),
              Card(
                color: const Color(0xFF3A2D1D),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    'Hinweis: Die Geburtszeit ist ungefähr. Aszendent, MC und Häuser können deshalb abweichen.',
                    style: const TextStyle(color: Color(0xFFF2D9A6), height: 1.4),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Center(
              child: InteractiveViewer(
                minScale: .8,
                maxScale: 3.5,
                boundaryMargin: const EdgeInsets.all(90),
                child: RadixPreview(size: 340, result: chart),
              ),
            ),
            if (chart != null) ...[
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFF17263D),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Berechnung erfolgreich',
                        style: TextStyle(
                          color: Color(0xFFE5C98F),
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Engine: ' + chart.engineId + ' ' + chart.engineVersion,
                        style: const TextStyle(color: Color(0xFFD5CCBD)),
                      ),
                      if (chart.ascendantLongitudeDegrees != null)
                        _ValueLine(
                          label: 'Aszendent',
                          value: chart.ascendantLongitudeDegrees!.toStringAsFixed(2) + '°',
                        ),
                      if (chart.midheavenLongitudeDegrees != null)
                        _ValueLine(
                          label: 'Medium Coeli',
                          value: chart.midheavenLongitudeDegrees!.toStringAsFixed(2) + '°',
                        ),
                      const Divider(color: Color(0xFF526078), height: 22),
                      const Text(
                        'Berechnete Positionen',
                        style: TextStyle(
                          color: Color(0xFFE5C98F),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final position in chart.positions)
                        _ValueLine(
                          label: position.bodyId,
                          value: position.longitudeDegrees.toStringAsFixed(2) + '°' +
                              (position.isRetrograde ? ' ℞' : ''),
                        ),
                      const Divider(color: Color(0xFF526078), height: 22),
                      const Text(
                        'Erkannte Hauptaspekte',
                        style: TextStyle(
                          color: Color(0xFFE5C98F),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (chart.aspects.isEmpty)
                        const Text(
                          'Innerhalb der eingestellten Orben wurden keine Hauptaspekte gefunden.',
                          style: TextStyle(color: Color(0xFFD5CCBD), height: 1.35),
                        ),
                      for (final aspect in chart.aspects)
                        _ValueLine(
                          label: aspect.firstBodyId + ' – ' + aspect.secondBodyId +
                              ' · ' + aspect.aspect.displayName,
                          value: 'Orb ' + aspect.orbDegrees.toStringAsFixed(2) + '°',
                        ),
                      if (chart.houseCuspsDegrees.isNotEmpty) ...[
                        const Divider(color: Color(0xFF526078), height: 22),
                        Text(
                          'Häusersystem: ' + (chart.effectiveHouseSystem ?? 'unbekannt'),
                          style: const TextStyle(color: Color(0xFFD5CCBD)),
                        ),
                        for (var i = 0; i < chart.houseCuspsDegrees.length; i++)
                          _ValueLine(
                            label: 'Haus ' + (i + 1).toString(),
                            value: chart.houseCuspsDegrees[i].toStringAsFixed(2) + '°',
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            const Card(
              color: Color(0xFF17263D),
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'So liest du den Kreis',
                      style: TextStyle(
                        color: Color(0xFFE5C98F),
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 10),
                    _LegendLine(symbol: '♈ – ♓', text: 'Die zwölf Tierkreiszeichen liegen außen im Ring.'),
                    _LegendLine(symbol: '1 – 12', text: 'Die Zahlen markieren die zwölf astrologischen Häuser.'),
                    _LegendLine(symbol: '☉ ☽ ♀', text: 'Die Symbole zeigen die berechneten Planetenpositionen im Tierkreis.'),
                    _LegendLine(symbol: '—', text: 'Die Linien verbinden Himmelskörper mit einem berechneten Hauptaspekt.'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              calculated
                  ? 'Positionen und Winkel stammen aus der aktiven Ephemeriden-Engine. Die Hauptaspekte werden separat in der Anwendung aus den berechneten Längenpositionen ermittelt. Die angezeigten Orben sind die aktuellen Anwendungsvorgaben.'
                  : 'Dies ist zunächst ein Gestaltungs-Prototyp. Es werden bewusst noch keine erfundenen Planetenpositionen oder Aspekte angezeigt. Die echten Positionen kommen erst aus der geprüften Berechnungs-Engine.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFB8B0A2), height: 1.45, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ValueLine extends StatelessWidget {
  const _ValueLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(color: Color(0xFFD5CCBD))),
          ),
          Text(
            value,
            style: const TextStyle(
              color: Color(0xFFE5C98F),
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendLine extends StatelessWidget {
  const _LegendLine({required this.symbol, required this.text});

  final String symbol;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 62,
            child: Text(symbol, style: const TextStyle(color: Color(0xFFE5C98F), fontSize: 14)),
          ),
          Expanded(
            child: Text(text, style: const TextStyle(color: Color(0xFFD5CCBD), height: 1.35)),
          ),
        ],
      ),
    );
  }
}
