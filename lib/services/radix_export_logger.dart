import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Collects detailed, local-only diagnostics for a single Radix PDF export.
class RadixExportLogger {
  RadixExportLogger() {
    record('DIAGNOSTIK GESTARTET');
    record('Flutter: ${Platform.version}');
    record('OS: ${Platform.operatingSystem}');
    record('OS-Version: ${Platform.operatingSystemVersion}');
    record('Debug-Modus: ${kDebugMode ? 'ja' : 'nein'}');
    record('Release-Modus: ${kReleaseMode ? 'ja' : 'nein'}');
    record('Dart-Produktionsmodus: ${kProfileMode ? 'Profil' : 'normal'}');
    recordMemory('Logger initialisiert');
    final views = WidgetsBinding.instance.platformDispatcher.views;
    record('Anzahl Display-Views: ${views.length}');
    for (var i = 0; i < views.length; i++) {
      final view = views[i];
      record('Display[$i]: physisch=${view.physicalSize}, DPR=${view.devicePixelRatio}');
    }
  }

  final StringBuffer _buffer = StringBuffer();
  DateTime? _startedAt;
  bool _saved = false;

  void startExport() {
    _startedAt = DateTime.now();
    record('========== PDF-EXPORT START ==========');
  }

  void record(String message) {
    final now = DateTime.now().toIso8601String();
    final elapsed = _startedAt == null
        ? 'vor Export'
        : '+${DateTime.now().difference(_startedAt!).inMilliseconds} ms';
    _buffer.writeln('[$now] [$elapsed] $message');
    debugPrint('[ASTRALIUM-PDF] $message');
  }

  void recordMemory(String label) {
    try {
      final rss = ProcessInfo.currentRss;
      record('SPEICHER [$label]: RSS=${(rss / (1024 * 1024)).toStringAsFixed(1)} MB ($rss Bytes)');
    } catch (error) {
      record('SPEICHER [$label]: nicht verfügbar: $error');
    }
  }

  void recordError(Object error, StackTrace stackTrace) {
    record('!!! EXPORT-FEHLER: ${error.runtimeType}: $error');
    record('STACKTRACE BEGIN');
    _buffer.writeln(stackTrace);
    record('STACKTRACE ENDE');
    recordMemory('direkt nach Fehler');
  }

  void recordChart({
    required String engineId,
    required String engineVersion,
    required int positions,
    required int aspects,
    required int houses,
    required int interpretationSections,
    required int interpretationCharacters,
    required String style,
    required String edition,
    required String depth,
  }) {
    record('RADIX: Engine=$engineId $engineVersion; Positionen=$positions; Aspekte=$aspects; Häuser=$houses');
    record('DEUTUNG: Abschnitte=$interpretationSections; Zeichen=$interpretationCharacters; Tiefe=$depth');
    record('PDF-OPTIONEN: Design=$style; Ausgabe=$edition');
  }

  void recordImage({
    required int width,
    required int height,
    required int pngBytes,
    required int pixelRatio,
  }) {
    record('RADIX-BILD: ${width}x$height px; PNG=${(pngBytes / 1024).toStringAsFixed(1)} KB; PixelRatio=$pixelRatio');
    recordMemory('nach Radix-Bildaufnahme');
  }

  Future<String?> saveToDownloads() async {
    if (_saved) return null;
    record('LOG-EXPORT ANGEFORDERT. Android-Dateiauswahl wird geöffnet; bitte den Ordner Downloads wählen.');
    recordMemory('vor Log-Speicherung');
    final stamp = DateTime.now().toIso8601String().replaceAll(':', '-');
    final bytes = Uint8List.fromList(utf8.encode(_buffer.toString()));
    final path = await FilePicker.platform.saveFile(
      dialogTitle: 'ASTRALIUM-Diagnose-Log speichern',
      fileName: 'ASTRALIUM_Radix_Export_Log_$stamp.txt',
      type: FileType.custom,
      allowedExtensions: const ['txt'],
      bytes: bytes,
    );
    if (path != null) {
      _saved = true;
      record('LOG-SPEICHERUNG ANGEFORDERT: $path');
    }
    return path;
  }

  String get contents => _buffer.toString();
}
