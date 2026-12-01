import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../domain/astrology/chart_calculation_result.dart';
import '../domain/astrology/radix_visual_style.dart';
import '../domain/astrology/radix_interpreter.dart';

enum RadixPdfEdition { dark, light, both }

class RadixPdfMetadata {
  const RadixPdfMetadata({
    required this.name,
    this.birthDate,
    this.birthTime,
    this.birthPlace,
    this.birthTimeApproximate = false,
  });

  final String name;
  final DateTime? birthDate;
  final String? birthTime;
  final String? birthPlace;
  final bool birthTimeApproximate;
}

class RadixPdfExporter {
  const RadixPdfExporter();

  Future<void> export({
    required ChartCalculationResult chart,
    required RadixInterpretation interpretation,
    required RadixPdfMetadata metadata,
    required RadixPdfVisualStyle style,
    required RadixPdfEdition edition,
    required Uint8List wheelPngDark,\n    required Uint8List wheelPngLight,
  }) async {
    if (!chart.isValid) {
      throw ArgumentError('Für den PDF-Export wird ein gültiges Radix benötigt.');
    }
    if (edition == RadixPdfEdition.dark || edition == RadixPdfEdition.both) {
      final bytes = await _build(
        chart: chart,
        interpretation: interpretation,
        metadata: metadata,
        style: style,
        wheelPng: wheelPngDark,
        dark: true,
      );
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'ASTRALIUM_Radix_${_safeName(metadata.name)}_Noir.pdf',
      );
    }
    if (edition == RadixPdfEdition.light || edition == RadixPdfEdition.both) {
      final bytes = await _build(
        chart: chart,
        interpretation: interpretation,
        metadata: metadata,
        style: style,
        wheelPng: wheelPngLight,
        dark: false,
      );
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'ASTRALIUM_Radix_${_safeName(metadata.name)}_Print.pdf',
      );
    }
  }

  Future<Uint8List> _build({
    required ChartCalculationResult chart,
    required RadixInterpretation interpretation,
    required RadixPdfMetadata metadata,
    required RadixPdfVisualStyle style,
    required Uint8List wheelPng,
    required bool dark,
  }) async {
    final colors = _Palette(dark: dark, style: style);
    final document = pw.Document(
      title: 'ASTRALIUM – Radix von ${metadata.name}',
      author: 'ASTRALIUM',
      subject: 'Persönliche astrologische Radixanalyse',
      theme: pw.ThemeData.withFont(
        base: pw.Font.helvetica(),
        bold: pw.Font.helveticaBold(),
        italic: pw.Font.helveticaOblique(),
        boldItalic: pw.Font.helveticaBoldOblique(),
      ),
    );
    final wheel = pw.MemoryImage(wheelPng);

    document.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (context) => pw.Container(
          color: colors.background,
          padding: const pw.EdgeInsets.fromLTRB(42, 48, 42, 38),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text(
                'A S T R A L I U M',
                style: pw.TextStyle(
                  color: colors.accent,
                  fontSize: 15,
                  letterSpacing: 3,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Container(width: 74, height: 1, color: colors.accent),
              pw.SizedBox(height: 32),
              pw.Text(
                'RADIX · PERSÖNLICHES DOSSIER',
                style: pw.TextStyle(
                  color: colors.muted,
                  fontSize: 8,
                  letterSpacing: 2,
                ),
              ),
              pw.SizedBox(height: 13),
              pw.Text(
                'Dein kosmisches Porträt',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  color: colors.foreground,
                  font: pw.Font.timesBold(),
                  fontSize: 28,
                ),
              ),
              pw.SizedBox(height: 10),
              pw.Text(
                'Eine astrologische Reise zu deinen inneren Anlagen',
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(color: colors.muted, fontSize: 10),
              ),
              pw.Spacer(),
              pw.Container(
                width: 360,
                height: 360,
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  shape: pw.BoxShape.circle,
                  border: pw.Border.all(color: colors.accent, width: 0.8),
                ),
                child: pw.Image(wheel, fit: pw.BoxFit.contain),
              ),
              pw.Spacer(),
              pw.Text(
                metadata.name,
                style: pw.TextStyle(
                  color: colors.foreground,
                  font: pw.Font.timesBold(),
                  fontSize: 21,
                ),
              ),
              pw.SizedBox(height: 7),
              pw.Text(
                _birthLine(metadata),
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(color: colors.muted, fontSize: 9),
              ),
              pw.SizedBox(height: 24),
              pw.Container(width: 74, height: 1, color: colors.accent),
              pw.SizedBox(height: 12),
              pw.Text(
                'ASTRALIUM · ASTROLOGISCHE RADIXANALYSE',
                style: pw.TextStyle(
                  color: colors.muted,
                  fontSize: 7,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    document.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(42, 44, 42, 48),
        pageTheme: pw.PageTheme(
          buildBackground: (context) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Container(color: colors.background),
          ),
        ),
        theme: pw.ThemeData.withFont(
          base: pw.Font.helvetica(),
          bold: pw.Font.helveticaBold(),
        ),
        header: (context) => _header(colors, 'DEIN RADIX'),
        footer: (context) => _footer(colors, context),
        build: (context) => [
          _sectionTitle('Deine Geburtsdaten', colors),
          _dataTable([
            ['Name', metadata.name],
            if (metadata.birthDate != null) ['Geburtsdatum', _date(metadata.birthDate!)],
            if (metadata.birthTime != null)
              ['Geburtszeit', '${metadata.birthTime}${metadata.birthTimeApproximate ? ' (ungefähr)' : ''}'],
            if (metadata.birthPlace != null && metadata.birthPlace!.isNotEmpty)
              ['Geburtsort', metadata.birthPlace!],
          ], colors),
          pw.SizedBox(height: 18),
          _sectionTitle('Berechnungsgrundlage', colors),
          _dataTable([
            ['Ephemeriden-Engine', '${chart.engineId} ${chart.engineVersion}'],
            ['Berechnet am (UTC)', chart.calculatedAtUtc.toIso8601String()],
            if (chart.effectiveHouseSystem != null)
              ['Häusersystem', chart.effectiveHouseSystem!],
            if (chart.usedPolarHouseFallback) ['Hinweis', 'Polare Häuser-Fallback-Berechnung verwendet'],
          ], colors),
          pw.SizedBox(height: 20),
          _sectionTitle('Deine persönliche Deutung', colors),
          for (final section in interpretation.sections) ...[
            pw.Container(
              margin: const pw.EdgeInsets.only(bottom: 13),
              padding: const pw.EdgeInsets.only(left: 12, top: 2, bottom: 3),
              decoration: pw.BoxDecoration(
                border: pw.Border(left: pw.BorderSide(color: colors.accent, width: 2)),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    section.title,
                    style: pw.TextStyle(
                      color: colors.heading,
                      font: pw.Font.timesBold(),
                      fontSize: 14,
                    ),
                  ),
                  if (section.subtitle != null) ...[
                    pw.SizedBox(height: 3),
                    pw.Text(section.subtitle!, style: pw.TextStyle(color: colors.muted, fontSize: 8)),
                  ],
                  pw.SizedBox(height: 6),
                  pw.Text(
                    section.body,
                    style: pw.TextStyle(color: colors.foreground, fontSize: 9.5, lineSpacing: 3.2),
                  ),
                ],
              ),
            ),
          ],
          pw.NewPage(),
          _sectionTitle('Berechnete Planetenpositionen', colors),
          _dataTable([
            for (final position in chart.positions)
              [_bodyName(position.bodyId), '${_sign(position.longitudeDegrees)} · ${(position.longitudeDegrees % 30).toStringAsFixed(2)}°${position.isRetrograde ? ' ℞' : ''}'],
          ], colors),
          if (chart.ascendantLongitudeDegrees != null) ...[
            pw.SizedBox(height: 16),
            _sectionTitle('Achsen und Häuser', colors),
            _dataTable([
              ['Aszendent', _degree(chart.ascendantLongitudeDegrees!)],
              if (chart.midheavenLongitudeDegrees != null)
                ['Himmelsmitte (MC)', _degree(chart.midheavenLongitudeDegrees!)],
              for (var i = 0; i < chart.houseCuspsDegrees.length; i++)
                ['Haus ${i + 1}', _degree(chart.houseCuspsDegrees[i])],
            ], colors),
          ],
          pw.SizedBox(height: 16),
          _sectionTitle('Berechnete Hauptaspekte', colors),
          if (chart.aspects.isEmpty)
            pw.Text('Innerhalb der eingestellten Orben wurden keine Hauptaspekte gefunden.',
                style: pw.TextStyle(color: colors.foreground, fontSize: 9))
          else
            _dataTable([
              for (final aspect in chart.aspects)
                [
                  '${_bodyName(aspect.firstBodyId)} – ${_bodyName(aspect.secondBodyId)}',
                  '${aspect.aspect.displayName} · Orb ${aspect.orbDegrees.toStringAsFixed(2)}°',
                ],
            ], colors),
          pw.SizedBox(height: 22),
          pw.Text(
            'Die astrologischen Deutungen sind als symbolische Impulse zur Selbstreflexion gedacht. '
            'Sie sind keine Diagnose und keine sichere Vorhersage. Positionen und Winkel beruhen auf '
            'der angegebenen Berechnungsgrundlage.',
            style: pw.TextStyle(color: colors.muted, fontSize: 8, lineSpacing: 2.5),
          ),
        ],
      ),
    );
    return document.save();
  }

  pw.Widget _header(_Palette colors, String label) => pw.Container(
        padding: const pw.EdgeInsets.only(bottom: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: colors.rule, width: .5)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text('ASTRALIUM', style: pw.TextStyle(color: colors.accent, fontSize: 8, letterSpacing: 2)),
            pw.Text(label, style: pw.TextStyle(color: colors.muted, fontSize: 7, letterSpacing: 1)),
          ],
        ),
      );

  pw.Widget _footer(_Palette colors, pw.Context context) => pw.Container(
        alignment: pw.Alignment.center,
        padding: const pw.EdgeInsets.only(top: 8),
        decoration: pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: colors.rule, width: .5)),
        ),
        child: pw.Text(
          'ASTRALIUM  ·  ${context.pageNumber}',
          style: pw.TextStyle(color: colors.muted, fontSize: 7, letterSpacing: 1),
        ),
      );

  pw.Widget _sectionTitle(String title, _Palette colors) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 9),
        child: pw.Text(
          title,
          style: pw.TextStyle(color: colors.heading, font: pw.Font.timesBold(), fontSize: 17),
        ),
      );

  pw.Widget _dataTable(List<List<String>> rows, _Palette colors) => pw.Table(
        columnWidths: {0: const pw.FlexColumnWidth(1.15), 1: const pw.FlexColumnWidth(1.85)},
        children: [
          for (var i = 0; i < rows.length; i++)
            pw.TableRow(
              decoration: pw.BoxDecoration(
                color: i.isEven ? colors.row : colors.background,
                border: pw.Border(bottom: pw.BorderSide(color: colors.rule, width: .35)),
              ),
              children: [
                for (var column = 0; column < 2; column++)
                  pw.Padding(
                    padding: const pw.EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                    child: pw.Text(
                      rows[i][column],
                      style: pw.TextStyle(
                        color: column == 0 ? colors.muted : colors.foreground,
                        fontSize: 8.5,
                        fontWeight: column == 0 ? pw.FontWeight.normal : pw.FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      );

  String _birthLine(RadixPdfMetadata metadata) {
    final values = <String>[];\n    if (metadata.birthDate != null) values.add(_date(metadata.birthDate!));
    if (metadata.birthTime != null) values.add(metadata.birthTime!);
    if (metadata.birthPlace != null && metadata.birthPlace!.isNotEmpty) values.add(metadata.birthPlace!);
    return values.join(' · ');
  }

  String _date(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  String _degree(double value) => '${_sign(value)} · ${(value % 30).toStringAsFixed(2)}°';

  String _sign(double longitude) {
    const signs = ['Widder', 'Stier', 'Zwillinge', 'Krebs', 'Löwe', 'Jungfrau', 'Waage', 'Skorpion', 'Schütze', 'Steinbock', 'Wassermann', 'Fische'];
    return signs[(longitude ~/ 30).clamp(0, 11)];
  }

  String _bodyName(String id) => switch (id.toLowerCase()) {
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
    'north_node_mean' || 'north_node_true' => 'Mondknoten',
    'lilith_mean' || 'lilith_osculating' => 'Lilith',
    'chiron' => 'Chiron',
    'ceres' => 'Ceres',
    'pallas' => 'Pallas',
    'juno' => 'Juno',
    'vesta' => 'Vesta',
    _ => id,
  };

  String _safeName(String name) => name
      .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
      .replaceAll(RegExp(r'_+'), '_')
      .replaceAll(RegExp(r'^_|_$'), '');
}

class _Palette {
  _Palette({required bool dark, required RadixPdfVisualStyle style})
      : background = dark ? PdfColor.fromHex(_darkBackground(style)) : PdfColors.white,
        foreground = dark ? PdfColor.fromHex('F2EAF4') : PdfColor.fromHex('252332'),
        heading = dark ? PdfColor.fromHex(_darkAccent(style)) : PdfColor.fromHex(_lightAccent(style)),
        accent = PdfColor.fromHex(dark ? _darkAccent(style) : _lightAccent(style)),
        muted = dark ? PdfColor.fromHex('B9B0C2') : PdfColor.fromHex('6D6875'),
        rule = dark ? PdfColor.fromHex('51465F') : PdfColor.fromHex('D9D5DE'),
        row = dark ? PdfColor.fromHex('211C2B') : PdfColor.fromHex('F5F3F7');

  final PdfColor background;
  final PdfColor foreground;
  final PdfColor heading;
  final PdfColor accent;
  final PdfColor muted;
  final PdfColor rule;
  final PdfColor row;

  static String _darkBackground(RadixPdfVisualStyle style) => switch (style) {
    RadixPdfVisualStyle.celestialNoir => '0B1424',
    RadixPdfVisualStyle.classicAstrologica => '211D1A',
    RadixPdfVisualStyle.modernMinimal => '111820',
    RadixPdfVisualStyle.mysticCosmos => '17112B',
    RadixPdfVisualStyle.astralAtlas => '0D1C2A',
  };

  static String _darkAccent(RadixPdfVisualStyle style) => switch (style) {
    RadixPdfVisualStyle.celestialNoir => 'D7B978',
    RadixPdfVisualStyle.classicAstrologica => 'C8A879',
    RadixPdfVisualStyle.modernMinimal => '8DB7C9',
    RadixPdfVisualStyle.mysticCosmos => 'B9A5F5',
    RadixPdfVisualStyle.astralAtlas => '8EB8C8',
  };

  static String _lightAccent(RadixPdfVisualStyle style) => switch (style) {
    RadixPdfVisualStyle.celestialNoir => '8B6B35',
    RadixPdfVisualStyle.classicAstrologica => '80613F',
    RadixPdfVisualStyle.modernMinimal => '426D82',
    RadixPdfVisualStyle.mysticCosmos => '65508E',
    RadixPdfVisualStyle.astralAtlas => '355F72',
  };
}
