import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../domain/astrology/chart_calculation_result.dart';
import '../domain/astrology/radix_interpreter.dart';
import '../domain/astrology/radix_visual_style.dart';
import '../models/birth_profile.dart';
import '../services/radix_pdf_exporter.dart';
import '../services/radix_export_logger.dart';
import '../widgets/radix_preview.dart';

class RadixScreen extends StatelessWidget {
  const RadixScreen({
    super.key,
    this.result,
    this.isApproximateBirthTime = false,
    this.profile,
  });

  final ChartCalculationResult? result;
  final bool isApproximateBirthTime;
  final BirthProfile? profile;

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
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => _RadixMagnifier(chart: chart),
                  ),
                ),
                icon: const Icon(Icons.zoom_in),
                label: const Text('Radix-Lupe öffnen'),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFE5C98F),
                ),
              ),
            ),
            if (chart != null) ...[
              const SizedBox(height: 12),
              ExpansionTile(
                initiallyExpanded: false,
                tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                collapsedIconColor: const Color(0xFFE5C98F),
                iconColor: const Color(0xFFE5C98F),
                title: const Text('Berechnete Positionen und Aspekte', style: TextStyle(color: Color(0xFFE5C98F), fontWeight: FontWeight.w600)),
                children: [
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
                          label: 'Himmelsmitte (MC)',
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
                          label: _germanBodyName(position.bodyId),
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
                          label: _germanBodyName(aspect.firstBodyId) + ' – ' +
                              _germanBodyName(aspect.secondBodyId) +
                              ' · ' + aspect.aspect.displayName,
                          value: 'Abweichung ' + aspect.orbDegrees.toStringAsFixed(2) + '°',
                        ),
                      if (chart.houseCuspsDegrees.isNotEmpty) ...[
                        const Divider(color: Color(0xFF526078), height: 22),
                        Text(
                          'Häusersystem: ' + _germanHouseSystemName(chart.effectiveHouseSystem),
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
              ),
            ],
            if (chart != null) ...[
              const SizedBox(height: 12),
              _RadixInterpretationPanel(
                chart: chart,
                profile: profile,
                isApproximateBirthTime: isApproximateBirthTime,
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


class _RadixInterpretationPanel extends StatefulWidget {
  const _RadixInterpretationPanel({required this.chart, this.profile, this.isApproximateBirthTime = false});
  final ChartCalculationResult chart;
  final BirthProfile? profile;
  final bool isApproximateBirthTime;
  @override
  State<_RadixInterpretationPanel> createState() => _RadixInterpretationPanelState();
}

class _RadixInterpretationPanelState extends State<_RadixInterpretationPanel> {
  InterpretationDepth _depth = InterpretationDepth.detailed;
  final RadixInterpreter _interpreter = const RadixInterpreter();

  String get _depthTitle => switch (_depth) {
    InterpretationDepth.compact => 'Persönliche Deutung',
    InterpretationDepth.detailed => 'Ausführliche Deutung',
    InterpretationDepth.professional => 'Professionelle Deutung',
  };

  @override
  Widget build(BuildContext context) {
    final interpretation = _interpreter.interpret(widget.chart, depth: _depth);
    return Card(
      color: const Color(0xFF17263D),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_depthTitle, style: TextStyle(color: Color(0xFFE5C98F), fontSize: 19, fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            const Text('Wähle, wie tief du in dein Radix eintauchen möchtest.', style: TextStyle(color: Color(0xFFD5CCBD), height: 1.4)),
            const SizedBox(height: 12),
            DropdownButtonFormField<InterpretationDepth>(
              value: _depth,
              dropdownColor: const Color(0xFF243650),
              decoration: const InputDecoration(
                labelText: 'Deutungstiefe',
                labelStyle: TextStyle(color: Color(0xFFE5C98F)),
                enabledBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFF526078))),
                focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: Color(0xFFE5C98F))),
              ),
              style: const TextStyle(color: Color(0xFFF2E7D2)),
              items: const [
                DropdownMenuItem(value: InterpretationDepth.compact, child: Text('Persönliche Deutung')),
                DropdownMenuItem(value: InterpretationDepth.detailed, child: Text('Ausführliche Deutung')),
                DropdownMenuItem(value: InterpretationDepth.professional, child: Text('Professionelle Deutung')),
              ],
              onChanged: (value) { if (value != null) setState(() => _depth = value); },
            ),
            const SizedBox(height: 14),
            for (var i = 0; i < interpretation.sections.length; i++) ...[
              if (i > 0) const Divider(color: Color(0xFF526078), height: 24),
              Text(interpretation.sections[i].title, style: const TextStyle(color: Color(0xFFE5C98F), fontSize: 16, fontWeight: FontWeight.w600)),
              if (interpretation.sections[i].subtitle != null) ...[
                const SizedBox(height: 3),
                Text(interpretation.sections[i].subtitle!, style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 12)),
              ],
              const SizedBox(height: 8),
              Text(interpretation.sections[i].body, style: const TextStyle(color: Color(0xFFD5CCBD), height: 1.55, fontSize: 14)),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _RadixPdfExportDialog(
                    chart: widget.chart,
                    interpretation: interpretation,
                    profile: widget.profile,
                    isApproximateBirthTime: widget.isApproximateBirthTime,
                  ),
                ),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('PDF erstellen'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFE5C98F),
                  side: const BorderSide(color: Color(0xFFC7A66A)),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RadixPreviewPage extends StatelessWidget {
  const _RadixPreviewPage({
    required this.label,
    required this.background,
    required this.wheelKey,
    required this.chart,
    required this.style,
    this.light = false,
  });

  final String label;
  final Color background;
  final GlobalKey wheelKey;
  final ChartCalculationResult chart;
  final RadixPdfVisualStyle style;
  final bool light;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Color(0xFFE5C98F),
            fontSize: 10,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        RepaintBoundary(
          key: wheelKey,
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: background, shape: BoxShape.circle),
            child: RadixPreview(
              size: 188,
              result: chart,
              style: style,
              light: light,
            ),
          ),
        ),
      ],
    );
  }
}

class _RadixPdfExportDialog extends StatefulWidget {
  const _RadixPdfExportDialog({
    required this.chart,
    required this.interpretation,
    required this.profile,
    required this.isApproximateBirthTime,
  });

  final ChartCalculationResult chart;
  final RadixInterpretation interpretation;
  final BirthProfile? profile;
  final bool isApproximateBirthTime;

  @override
  State<_RadixPdfExportDialog> createState() => _RadixPdfExportDialogState();
}

class _RadixPdfExportDialogState extends State<_RadixPdfExportDialog> {
  final GlobalKey _wheelKey = GlobalKey();
  RadixPdfVisualStyle? _style;
  RadixPdfEdition _edition = RadixPdfEdition.dark;
  bool _exporting = false;
  double _progress = 0;
  String _progressMessage = 'Bereite Export vor …';
  final RadixExportLogger _logger = RadixExportLogger();

  void _reportProgress(double value, String message) {
    _logger.record('FORTSCHRITT ${(value * 100).round()}%: $message');
    _logger.recordMemory(message);
    if (!mounted) return;
    setState(() {
      _progress = value;
      _progressMessage = message;
    });
  }

  Future<Uint8List> _captureWheel() async {
    _logger.record('SCHRITT: RenderObject der Radix-Vorschau suchen');
    _logger.recordMemory('vor Grafikaufnahme');
    final renderObject = _wheelKey.currentContext?.findRenderObject();
    if (renderObject is! RenderRepaintBoundary) {
      throw StateError('Die Radix-Vorschau konnte nicht vorbereitet werden.');
    }
    _logger.record('SCHRITT: RenderObject gefunden; Bildaufnahme mit PixelRatio 2 beginnt');
    final image = await renderObject.toImage(pixelRatio: 2);
    try {
      _logger.record('Grafikaufnahme fertig: ${image.width}x${image.height} px');
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) throw StateError('Die Radix-Grafik konnte nicht exportiert werden.');
      final bytes = data.buffer.asUint8List();
      _logger.recordImage(width: image.width, height: image.height, pngBytes: bytes.length, pixelRatio: 2);
      return bytes;
    } finally {
      image.dispose();
    }
  }

  Future<void> _export() async {
    final style = _style;
    if (style == null || _exporting) return;
    _logger.startExport();
    _logger.recordChart(
      engineId: widget.chart.engineId,
      engineVersion: widget.chart.engineVersion,
      positions: widget.chart.positions.length,
      aspects: widget.chart.aspects.length,
      houses: widget.chart.houseCuspsDegrees.length,
      interpretationSections: widget.interpretation.sections.length,
      interpretationCharacters: widget.interpretation.sections.fold<int>(0, (sum, section) => sum + section.body.length),
      style: style.name,
      edition: _edition.name,
      depth: widget.interpretation.depth.name,
    );
    _logger.recordMemory('unmittelbar vor Exportstart');
    setState(() {
      _exporting = true;
      _progress = 0.08;
      _progressMessage = 'Radix-Grafik wird vorbereitet …';
    });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final wheelPng = await _captureWheel();
      _logger.record('SCHRITT: Radix-PNG erfolgreich erzeugt (${wheelPng.length} Bytes)');
      _reportProgress(0.28, 'Radix-Daten werden zusammengestellt …');
      await Future<void>.delayed(Duration.zero);
      final profile = widget.profile;
      final metadata = RadixPdfMetadata(
        name: profile?.name ?? 'Dein Radix',
        birthDate: profile?.birthDate,
        birthTime: profile?.birthTime,
        birthPlace: profile?.birthPlace,
        birthTimeApproximate: widget.isApproximateBirthTime,
      );
      await const RadixPdfExporter().export(
        chart: widget.chart,
        interpretation: widget.interpretation,
        metadata: metadata,
        style: style,
        edition: _edition,
        wheelPng: wheelPng,
        onProgress: _reportProgress,
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error, stackTrace) {
      _logger.recordError(error, stackTrace);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 15),
          content: Text('PDF-Export fehlgeschlagen: $error'),
          action: SnackBarAction(
            label: 'LOG SPEICHERN',
            onPressed: () async {
              try {
                final path = await _logger.saveToDownloads();
                if (!mounted || path == null) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Diagnose-Log wurde gespeichert.')),
                );
              } catch (saveError, saveStack) {
                _logger.record('LOG-SPEICHERFEHLER: $saveError');
                _logger.record('LOG-SPEICHER-STACKTRACE: $saveStack');
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Log konnte nicht gespeichert werden: $saveError')),
                );
              }
            },
          ),
        ),
      );
      setState(() {
        _exporting = false;
        _progress = 0;
        _progressMessage = 'Bereite Export vor …';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final previewStyle = _style ?? RadixPdfVisualStyle.celestialNoir;
    return AlertDialog(
      backgroundColor: const Color(0xFF17263D),
      title: const Text(
        'Dein ASTRALIUM-PDF',
        style: TextStyle(color: Color(0xFFF2E7D2)),
      ),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Wähle für diesen Export ein Radix-Design.',
                style: TextStyle(color: Color(0xFFD5CCBD)),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 236,
                child: _RadixPreviewPage(
                  label: _edition == RadixPdfEdition.dark
                      ? 'DUNKLE AUSGABE'
                      : 'DRUCKAUSGABE',
                  background: _edition == RadixPdfEdition.dark
                      ? const Color(0xFF0B1424)
                      : const Color(0xFFFAF9F6),
                  wheelKey: _wheelKey,
                  chart: widget.chart,
                  style: previewStyle,
                  light: _edition == RadixPdfEdition.light,
                ),
              ),
              const SizedBox(height: 4),
              const Center(
                child: Text(
                  'Die Vorschau passt sich deiner gewählten PDF-Ausgabe an.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFFB8B0A2), fontSize: 10),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final style in RadixPdfVisualStyle.values)
                    SizedBox(
                      width: 145,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: _exporting ? null : () => setState(() => _style = style),
                        child: Container(
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: _style == style
                                ? const Color(0xFF293B56)
                                : const Color(0xFF101B2D),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _style == style
                                  ? const Color(0xFFE5C98F)
                                  : const Color(0xFF526078),
                              width: _style == style ? 1.5 : .7,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _style == style ? Icons.radio_button_checked : Icons.radio_button_off,
                                color: const Color(0xFFE5C98F),
                                size: 17,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  style.label,
                                  style: const TextStyle(
                                    color: Color(0xFFF2E7D2),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              if (_style != null) ...[
                const SizedBox(height: 7),
                Text(
                  _style!.description,
                  style: const TextStyle(color: Color(0xFFB8B0A2), fontSize: 11),
                ),
              ],
              if (_exporting) ...[
                const SizedBox(height: 12),
                LinearProgressIndicator(value: _progress),
                const SizedBox(height: 7),
                Text(
                  _progressMessage,
                  style: const TextStyle(color: Color(0xFFD5CCBD), fontSize: 12),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'PDF-Ausgabe',
                style: TextStyle(color: Color(0xFFE5C98F), fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<RadixPdfEdition>(
                value: _edition,
                dropdownColor: const Color(0xFF243650),
                style: const TextStyle(color: Color(0xFFF2E7D2)),
                decoration: const InputDecoration(
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Color(0xFF526078)),
                  ),
                ),
                items: const [
                  DropdownMenuItem(value: RadixPdfEdition.dark, child: Text('Nur dunkle Ausgabe')),
                  DropdownMenuItem(value: RadixPdfEdition.light, child: Text('Nur helle Druckausgabe')),
                ],
                onChanged: _exporting ? null : (value) {
                  if (value != null) setState(() => _edition = value);
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _exporting ? null : () => Navigator.of(context).pop(),
          child: const Text('Abbrechen'),
        ),
        FilledButton.icon(
          onPressed: _style == null || _exporting ? null : _export,
          icon: _exporting
              ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.picture_as_pdf),
          label: Text(_exporting ? 'Erstelle PDF …' : 'PDF exportieren'),
        ),
      ],
    );
  }
}

class _RadixMagnifier extends StatefulWidget {
  const _RadixMagnifier({required this.chart});

  final ChartCalculationResult? chart;

  @override
  State<_RadixMagnifier> createState() => _RadixMagnifierState();
}

class _RadixMagnifierState extends State<_RadixMagnifier> {
  final TransformationController _controller = TransformationController();
  static const double _minimumScale = 0.75;
  static const double _maximumScale = 7;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _zoom(double factor) {
    final current = _controller.value;
    final scale = current.getMaxScaleOnAxis();
    final target = (scale * factor).clamp(_minimumScale, _maximumScale);
    final ratio = target / scale;
    final bounds = context.size;
    if (bounds == null) return;
    final focal = Offset(bounds.width / 2, bounds.height / 2);
    _controller.value = Matrix4.translationValues(focal.dx, focal.dy, 0)
      ..multiply(Matrix4.diagonal3Values(ratio, ratio, 1))
      ..multiply(Matrix4.translationValues(-focal.dx, -focal.dy, 0))
      ..multiply(current);
  }

  void _reset() {
    _controller.value = Matrix4.identity();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080F1D),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111D31),
        foregroundColor: const Color(0xFFF2E7D2),
        title: const Text('Radix-Lupe'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Text(
                'Mit zwei Fingern zoomen · Mit einem Finger verschieben',
                textAlign: TextAlign.center,
                style: TextStyle(color: Color(0xFFD5CCBD), fontSize: 12),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final diameter = constraints.maxWidth < constraints.maxHeight
                      ? constraints.maxWidth * 0.92
                      : constraints.maxHeight * 0.92;
                  return ClipRect(
                    child: InteractiveViewer(
                      transformationController: _controller,
                      minScale: _minimumScale,
                      maxScale: _maximumScale,
                      boundaryMargin: const EdgeInsets.all(1500),
                      constrained: false,
                      child: SizedBox(
                        width: diameter,
                        height: diameter,
                        child: RadixPreview(size: diameter, result: widget.chart),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Verkleinern',
                    onPressed: () => _zoom(0.75),
                    icon: const Icon(Icons.remove),
                  ),
                  TextButton.icon(
                    onPressed: _reset,
                    icon: const Icon(Icons.center_focus_strong),
                    label: const Text('Zurücksetzen'),
                    style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFE5C98F),
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Vergrößern',
                    onPressed: () => _zoom(1.35),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}


/// Converts stable calculation identifiers into reader-friendly German labels.
/// Unknown identifiers remain visible instead of being silently discarded.
String _germanBodyName(String bodyId) => switch (bodyId.toLowerCase()) {
  'sun' => 'Sonne',
  'moon' => 'Mond',
  'mercury' => 'Merkur',
  'venus' => 'Venus',
  'mars' => 'Mars',
  'jupiter' => 'Jupiter',
  'saturn' => 'Saturn',
  'uranus' => 'Uranus',
  'neptune' => 'Neptun',
  'pluto' => 'Pluto',
  'north_node_mean' => 'Aufsteigender Mondknoten (mittlere Position)',
  'north_node_true' || 'north_node_osculating' => 'Aufsteigender Mondknoten (wahre Position)',
  'south_node_mean' => 'Absteigender Mondknoten (mittlere Position)',
  'south_node_true' || 'south_node_osculating' => 'Absteigender Mondknoten (wahre Position)',
  'lilith_mean' => 'Schwarzer Mond (mittlere Lilith)',
  'lilith_osculating' || 'lilith_true' => 'Schwarzer Mond (wahre Lilith)',
  'chiron' => 'Chiron',
  'ceres' => 'Ceres',
  'pallas' => 'Pallas',
  'juno' => 'Juno',
  'vesta' => 'Vesta',
  _ => bodyId,
};

String _germanHouseSystemName(String? system) {
  final normalized = system?.trim().toLowerCase();
  return switch (normalized) {
    'placidus' => 'Placidus-Häusersystem',
    'koch' => 'Koch-Häusersystem',
    'whole sign' || 'whole_sign' || 'wholesign' => 'Ganzzeichenhäuser',
    'equal' || 'equal house' || 'equal_house' => 'Gleiches Häusersystem',
    'regiomontanus' => 'Regiomontanus-Häusersystem',
    'campanus' => 'Campanus-Häusersystem',
    'porphyry' => 'Porphyrius-Häusersystem',
    'alcabitius' => 'Alcabitius-Häusersystem',
    null || '' => 'unbekannt',
    _ => system!,
  };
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
