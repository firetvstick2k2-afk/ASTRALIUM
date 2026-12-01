import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';

import '../infrastructure/ephemeris/ephemeris_runtime.dart';
import '../services/ephemeris_download_service.dart';
import '../services/tsl1_license_service.dart';
import 'license_screen.dart';
import '../widgets/cosmic_background.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.runtime, required this.licenseService});

  final EphemerisRuntime runtime;
  final Tsl1LicenseService licenseService;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final Map<String, String?> _installed = {};
  String? _downloading;
  int _received = 0;
  int _total = 0;
  String _progressVerb = 'geladen';
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    for (final kernel in EphemerisKernel.available) {
      final path = await widget.runtime.installedPathFor(kernel);
      if (!mounted) return;
      setState(() => _installed[kernel.id] = path);
    }
  }

  Future<void> _download(EphemerisKernel kernel) async {
    setState(() {
      _downloading = kernel.id;
      _received = 0;
      _total = 0;
      _progressVerb = 'geladen';
      _error = null;
    });
    try {
      final path = await widget.runtime.downloadKernel(
        kernel,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
          });
        },
      );
      if (!mounted) return;
      setState(() => _installed[kernel.id] = path);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }


  Future<void> _import(EphemerisKernel kernel) async {
    try {
      final selected = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const ['bsp'],
      );
      if (selected == null) return;
      final stream = selected.readAsByteStream();
      final total = selected.lengthSync() ?? await selected.length() ?? -1;
      setState(() {
        _downloading = kernel.id;
        _received = 0;
        _total = total;
        _progressVerb = 'importiert';
        _error = null;
      });
      final path = await widget.runtime.importKernel(
        kernel,
        stream,
        total: total,
        onProgress: (received, expected) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = expected;
          });
        },
      );
      if (!mounted) return;
      setState(() => _installed[kernel.id] = path);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${kernel.title} wurde offline importiert und geprüft.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  Future<void> _export(EphemerisKernel kernel) async {
    try {
      final directory = await FilePicker.pickDirectory();
      if (directory == null) return;
      if (!mounted) return;
      setState(() {
        _downloading = kernel.id;
        _received = 0;
        _total = 0;
        _progressVerb = 'exportiert';
        _error = null;
      });
      await widget.runtime.exportKernel(
        kernel,
        directory.toString(),
        onProgress: (copied, total) {
          if (!mounted) return;
          setState(() {
            _received = copied;
            _total = total;
          });
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${kernel.fileName} wurde vollständig exportiert.')),
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  Future<void> _delete(EphemerisKernel kernel) async {
    try {
      await widget.runtime.deleteKernel(kernel);
      if (!mounted) return;
      setState(() {
        _installed[kernel.id] = null;
        _error = null;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  Future<void> _activate(EphemerisKernel kernel) async {
    setState(() => _error = null);
    try {
      await widget.runtime.activate(kernel);
      if (!mounted) return;
      setState(() {});
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error.toString());
    }
  }

  String _bytes(int value) {
    if (value >= 1024 * 1024) return '${(value / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(value / 1024).toStringAsFixed(0)} KB';
  }

  @override
  Widget build(BuildContext context) {
    final matches = EphemerisKernel.available
        .where((kernel) => kernel.id == _downloading)
        .toList();
    final downloading = matches.isEmpty ? null : matches.first;
    final double? progress = _total > 0
        ? (_received / _total).clamp(0.0, 1.0).toDouble()
        : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Einstellungen')),
      body: CosmicBackground(
        child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'ASTRONOMISCHE DATEN',
            style: TextStyle(
              color: Color(0xFFFFE7A3),
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Lade die JPL-Ephemeriden einmalig auf dein Gerät. Danach stehen sie auch ohne Internetverbindung zur Verfügung.',
            style: const TextStyle(color: Color(0xFFF1F4FA), height: 1.45, shadows: [Shadow(color: Colors.black87, blurRadius: 5)]),
          ),
          if (widget.runtime.restoreError != null) ...[
            const SizedBox(height: 12),
            Text('Wiederherstellung fehlgeschlagen: ${widget.runtime.restoreError}',
                style: const TextStyle(color: Colors.red)),
          ],
          if (widget.runtime.persistenceWarning != null) ...[
            const SizedBox(height: 8),
            Text(widget.runtime.persistenceWarning!,
                style: const TextStyle(color: Color(0xFFFFE7A3), shadows: [Shadow(color: Colors.black87, blurRadius: 5)])),
          ],
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFF17263D),
            child: ListTile(
              leading: const Icon(Icons.verified_user_outlined, color: Color(0xFF9A7135)),
              title: const Text('ASTRALIUM-Lizenz', style: TextStyle(color: Color(0xFFF2E7D2), fontWeight: FontWeight.w600)),
              subtitle: const Text('Lizenzschlüssel eingeben und Aktivierung verwalten', style: TextStyle(color: Color(0xFFD5DCE8))),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFE5C98F)),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => LicenseScreen(service: widget.licenseService)),
              ),
            ),
          ),
          const SizedBox(height: 16),
          for (final kernel in EphemerisKernel.available)
            _kernelCard(kernel),
          if (downloading != null) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(value: progress),
            const SizedBox(height: 6),
            Text(
              _total > 0
                  ? '${_bytes(_received)} von ${_bytes(_total)} $_progressVerb'
                  : '${_bytes(_received)} $_progressVerb',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFFF1F4FA), shadows: [Shadow(color: Colors.black87, blurRadius: 5)]),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red)),
          ],
          const SizedBox(height: 16),
          const Text(
            'Die Dateien werden vor der Installation vollständig per SHA-256 geprüft. Beschädigte oder unvollständige Downloads werden nicht übernommen.',
            style: TextStyle(color: Color(0xFF716653), fontSize: 12, height: 1.4),
          ),
        ],
      ),
      ),
    );
  }

  Widget _kernelCard(EphemerisKernel kernel) {
    final path = _installed[kernel.id];
    final isDownloading = _downloading == kernel.id;
    final isBusy = _downloading != null;
    final isActive = widget.runtime.activeKernelId == kernel.id;
    final anotherKernelActive = widget.runtime.hasActiveEngine && !isActive;
    return Card(
      color: const Color(0xFF17263D),
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    kernel.title,
                    style: const TextStyle(
                      color: Color(0xFFF2E7D2),
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (isActive)
                  const Chip(
                    backgroundColor: Color(0xFF263D52),
                    avatar: Icon(Icons.stars, size: 16, color: Color(0xFF8EE0A1)),
                    label: Text('Aktiv für Berechnungen', style: TextStyle(color: Color(0xFFF1F4FA))),
                  )
                else if (path != null)
                  const Chip(
                    backgroundColor: Color(0xFF263D52),
                    avatar: Icon(Icons.check_circle, size: 16, color: Color(0xFF8EE0A1)),
                    label: Text('Lokal gespeichert', style: TextStyle(color: Color(0xFFF1F4FA))),
                  )
                else if (kernel.id == 'de442')
                  const Chip(backgroundColor: Color(0xFF263D52), label: Text('Empfohlen', style: TextStyle(color: Color(0xFFF1F4FA)))),
              ],
            ),
            Text(kernel.coverage, style: const TextStyle(color: Color(0xFFF1F4FA))),
            Text(kernel.sizeLabel, style: const TextStyle(color: Color(0xFFEAF0FA))),
            if (path != null)
              Text(
                'Lokal gespeichert: ${File(path).parent.path}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFFB8C4D6)),
              ),
            const SizedBox(height: 12),
            if (path != null && !isActive) ...[
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF315D91), foregroundColor: Colors.white, disabledBackgroundColor: const Color(0xFF34445A), disabledForegroundColor: const Color(0xFFD0D8E4)),
                onPressed: isBusy || anotherKernelActive
                    ? null
                    : () => _activate(kernel),
                icon: const Icon(Icons.play_circle_outline),
                label: Text(anotherKernelActive
                    ? 'Neustart zum Wechseln erforderlich'
                    : 'Für Berechnungen aktivieren'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFE5C98F), side: const BorderSide(color: Color(0xFFB99D68)), disabledForegroundColor: const Color(0xFFB8C4D6)),
                onPressed: isBusy ? null : () => _delete(kernel),
                icon: const Icon(Icons.delete_outline),
                label: const Text('Vom Gerät löschen'),
              ),
            ] else if (isActive)
              const Text('Diese Datei bleibt bis zum Beenden der App geöffnet.',
                  style: TextStyle(color: Color(0xFFB8C4D6), fontSize: 12))
            else if (path == null)
              FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFF315D91), foregroundColor: Colors.white, disabledBackgroundColor: const Color(0xFF34445A), disabledForegroundColor: const Color(0xFFD0D8E4)),
                onPressed: isBusy ? null : () => _download(kernel),
                icon: isDownloading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.download),
                label: Text(isDownloading ? 'Wird geladen …' : 'Herunterladen'),
              ),
            if (!isActive) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFE5C98F), side: const BorderSide(color: Color(0xFFB99D68)), disabledForegroundColor: const Color(0xFFB8C4D6)),
                onPressed: isBusy ? null : () => _import(kernel),
                icon: const Icon(Icons.folder_open),
                label: const Text('Datei offline importieren'),
              ),
            ],
            if (path != null && Platform.isAndroid) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(foregroundColor: const Color(0xFFE5C98F), side: const BorderSide(color: Color(0xFFB99D68)), disabledForegroundColor: const Color(0xFFB8C4D6)),
                onPressed: isBusy ? null : () => _export(kernel),
                icon: const Icon(Icons.save_alt),
                label: const Text('Datei speichern unter …'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
