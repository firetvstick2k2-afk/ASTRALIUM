import 'package:shared_preferences/shared_preferences.dart';

import '../../application/ports/ephemeris_engine.dart';
import '../../services/ephemeris_download_service.dart';
import 'hevelius_ephemeris_engine.dart';

typedef EphemerisEngineFactory = EphemerisEngine Function(String path);
typedef LoadKernelSelection = Future<String?> Function();
typedef SaveKernelSelection = Future<void> Function(String? kernelId);

/// Owns the single Hevelius engine for the lifetime of the app process.
///
/// A file opened by [HeveliusEphemerisEngine.fromSpkFilePath] remains open
/// until process exit. This owner therefore never switches or disposes an
/// active engine; changing kernels requires an app restart.
class EphemerisRuntime {
  EphemerisRuntime({
    required EphemerisDownloadService downloads,
    List<EphemerisKernel> kernels = EphemerisKernel.available,
    EphemerisEngineFactory? engineFactory,
    LoadKernelSelection? loadSelection,
    SaveKernelSelection? saveSelection,
  })  : _downloads = downloads,
        _kernels = List.unmodifiable(kernels),
        _engineFactory =
            engineFactory ?? HeveliusEphemerisEngine.fromSpkFilePath,
        _loadSelection = loadSelection ?? _loadSavedSelection,
        _saveSelection = saveSelection ?? _saveSavedSelection;

  static const _selectionKey = 'horoskopium.active_ephemeris.v1';

  final EphemerisDownloadService _downloads;
  final List<EphemerisKernel> _kernels;
  final EphemerisEngineFactory _engineFactory;
  final LoadKernelSelection _loadSelection;
  final SaveKernelSelection _saveSelection;

  EphemerisEngine? _activeEngine;
  String? _activeKernelId;
  Future<EphemerisEngine?>? _restoreFuture;
  Future<EphemerisEngine>? _activationFuture;
  String? _activationKernelId;
  String? _activePath;
  final Set<String> _mutatingKernelIds = {};

  String? get activeKernelId => _activeKernelId;
  EphemerisEngine? get activeEngine => _activeEngine;
  bool get hasActiveEngine => _activeEngine != null;
  String? get persistenceWarning { return _persistenceWarning; }
  String? _persistenceWarning;
  String? restoreError;

  /// Restores the previously selected kernel once per process.
  ///
  /// Concurrent callers share the same future, preventing duplicate SPK opens.
  Future<EphemerisEngine?> restore() {
    return _restoreFuture ??= _restoreSavedKernel();
  }

  Future<EphemerisEngine?> _restoreSavedKernel() async {
    try {
      // Activation may have started before the first restore request. Reuse
      // that in-flight open instead of racing it or opening a second SPK file.
      final activating = _activationFuture;
      if (activating != null) return await activating;
      if (_activeEngine != null) return _activeEngine;

      final savedId = await _loadSelection();
      // Keep this guard after the asynchronous preference read as well: an
      // already-open engine always wins over a stale persisted selection.
      if (_activeEngine != null) return _activeEngine;
      if (savedId == null || savedId.isEmpty) return null;
      final matches =
          _kernels.where((kernel) => kernel.id == savedId);
      if (matches.isEmpty) {
        restoreError = 'Die gespeicherte Ephemeride ist unbekannt.';
        await _saveSelection(null);
        return null;
      }
      return await _openKernel(matches.first, persistSelection: false);
    } catch (error) {
      restoreError = error.toString();
      return null;
    }
  }

  /// Returns the verified local path without revalidating an open SPK file.
  Future<String?> installedPathFor(EphemerisKernel kernel) async {
    final catalogKernel = _catalogKernel(kernel);
    if (_activeKernelId == kernel.id) return _activePath;
    if (_activationKernelId == kernel.id) {
      throw StateError('Diese Ephemeride wird gerade aktiviert.');
    }
    return _downloads.installedPath(catalogKernel);
  }

  /// Downloads a kernel only when it is not active or being opened.
  Future<String> downloadKernel(
    EphemerisKernel kernel, {
    required void Function(int received, int total) onProgress,
  }) async {
    final catalogKernel = _catalogKernel(kernel);
    if (_activeKernelId == kernel.id || _activationKernelId == kernel.id) {
      throw StateError('Eine aktive oder gerade geöffnete Ephemeride darf nicht ersetzt werden.');
    }
    if (!_mutatingKernelIds.add(kernel.id)) {
      throw StateError('Für diese Ephemeride läuft bereits eine Dateiaktion.');
    }
    try {
      return await _downloads.download(catalogKernel, onProgress: onProgress);
    } finally {
      _mutatingKernelIds.remove(kernel.id);
    }
  }


  /// Imports a user-selected kernel stream, verifies it, then atomically installs it.
  Future<String> importKernel(
    EphemerisKernel kernel,
    Stream<List<int>> bytes, {
    required void Function(int received, int total) onProgress,
    int total = -1,
  }) async {
    final catalogKernel = _catalogKernel(kernel);
    if (_activeKernelId == kernel.id || _activationKernelId == kernel.id) {
      throw StateError('Eine aktive oder gerade geöffnete Ephemeride darf nicht ersetzt werden.');
    }
    if (!_mutatingKernelIds.add(kernel.id)) {
      throw StateError('Für diese Ephemeride läuft bereits eine Dateiaktion.');
    }
    try {
      return await _downloads.importStream(
        catalogKernel,
        bytes,
        total: total,
        onProgress: onProgress,
      );
    } finally {
      _mutatingKernelIds.remove(kernel.id);
    }
  }

  /// Exports an installed kernel without changing or replacing its source.
  Future<void> exportKernel(
    EphemerisKernel kernel,
    String directoryUri, {
    required void Function(int copied, int total) onProgress,
  }) async {
    final catalogKernel = _catalogKernel(kernel);
    if (_activationKernelId == kernel.id) {
      throw StateError('Diese Ephemeride wird gerade aktiviert.');
    }
    if (!_mutatingKernelIds.add(kernel.id)) {
      throw StateError('Für diese Ephemeride läuft bereits eine Dateiaktion.');
    }
    try {
      await _downloads.exportToSafDirectory(
        catalogKernel,
        directoryUri,
        onProgress: onProgress,
      );
    } finally {
      _mutatingKernelIds.remove(kernel.id);
    }
  }

  EphemerisKernel _catalogKernel(EphemerisKernel kernel) {
    final matches = _kernels.where((item) =>
        item.id == kernel.id && item.fileName == kernel.fileName);
    if (matches.isEmpty) {
      throw ArgumentError.value(kernel.id, 'kernel', 'Unknown ephemeris kernel.');
    }
    return matches.first;
  }

  /// Activates a verified, locally stored kernel exactly once.
  ///
  /// A different kernel cannot be activated after one has been opened because
  /// the underlying SPK file has no supported close operation.
  Future<EphemerisEngine> activate(EphemerisKernel kernel) async {
    final restoring = _restoreFuture;
    if (restoring != null) await restoring;

    final active = _activeEngine;
    if (active != null) {
      if (_activeKernelId == kernel.id) return active;
      throw StateError(
        'Eine andere Ephemeride ist bereits aktiv. '
        'Bitte Horoskopium neu starten, um den Kernel zu wechseln.',
      );
    }

    if (_mutatingKernelIds.contains(kernel.id)) {
      throw StateError('Für diese Ephemeride läuft gerade eine Dateiaktion.');
    }

    final pending = _activationFuture;
    if (pending != null) {
      if (_activationKernelId != kernel.id) {
        throw StateError('Eine andere Ephemeride wird gerade aktiviert.');
      }
      return pending;
    }

    final future = _openKernel(kernel, persistSelection: true);
    _activationKernelId = kernel.id;
    _activationFuture = future;
    try {
      return await future;
    } finally {
      _activationFuture = null;
      _activationKernelId = null;
    }
  }

  Future<EphemerisEngine> _openKernel(
    EphemerisKernel kernel, {
    required bool persistSelection,
  }) async {
    final catalogMatches =
        _kernels.where((item) => item.id == kernel.id);
    if (catalogMatches.isEmpty || catalogMatches.first.fileName != kernel.fileName) {
      throw ArgumentError.value(kernel.id, 'kernel', 'Unknown ephemeris kernel.');
    }

    final path = await _downloads.installedPath(catalogMatches.first);
    if (path == null) {
      throw StateError(
        '${kernel.title} ist nicht lokal vorhanden oder die Prüfsumme ist ungültig.',
      );
    }

    // Opening is synchronous in the current Hevelius SPK API. Store the
    // resulting engine immediately: even a later preference write failure
    // must not cause another open attempt in this process.
    final engine = _engineFactory(path);
    _activeEngine = engine;
    _activeKernelId = kernel.id;
    _activePath = path;
    restoreError = null;

    if (persistSelection) {
      try {
        await _saveSelection(kernel.id);
        _persistenceWarning = null;
      } catch (error) {
        _persistenceWarning =
            'Die Ephemeride ist für diese Sitzung aktiv, konnte aber nicht '
            'für den nächsten App-Start gespeichert werden: $error';
      }
    }
    return engine;
  }

  /// Deletes only an inactive kernel. The guard is enforced below the UI.
  Future<void> deleteKernel(EphemerisKernel kernel) async {
    final catalogKernel = _catalogKernel(kernel);
    final restoring = _restoreFuture;
    if (restoring != null) await restoring;
    if (_activeKernelId == kernel.id ||
        _activationKernelId == kernel.id) {
      throw StateError(
        'Die aktive Ephemeride kann während dieser App-Sitzung '
        'nicht gelöscht werden. Bitte zuerst die App neu starten.',
      );
    }
    if (!_mutatingKernelIds.add(kernel.id)) {
      throw StateError('Für diese Ephemeride läuft bereits eine Dateiaktion.');
    }
    try {
      await _downloads.delete(catalogKernel);
    } finally {
      _mutatingKernelIds.remove(kernel.id);
    }
  }

  static Future<String?> _loadSavedSelection() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getString(_selectionKey);
  }

  static Future<void> _saveSavedSelection(String? kernelId) async {
    final preferences = await SharedPreferences.getInstance();
    if (kernelId == null) {
      await preferences.remove(_selectionKey);
    } else {
      await preferences.setString(_selectionKey, kernelId);
    }
  }
}
