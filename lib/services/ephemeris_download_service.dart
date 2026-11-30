import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:saf_stream/saf_stream.dart';

/// JPL planetary kernels available for local, offline use.
class EphemerisKernel {
  const EphemerisKernel({
    required this.id,
    required this.fileName,
    required this.title,
    required this.coverage,
    required this.sizeLabel,
    required this.url,
    required this.sha256,
  });

  final String id;
  final String fileName;
  final String title;
  final String coverage;
  final String sizeLabel;
  final String url;
  final String sha256;

  static const de440s = EphemerisKernel(
    id: 'de440s',
    fileName: 'de440s.bsp',
    title: 'DE440s',
    coverage: '26.12.1849 – 22.01.2150',
    sizeLabel: 'ca. 32 MB',
    url: 'https://ssd.jpl.nasa.gov/ftp/eph/planets/bsp/de440s.bsp',
    sha256: 'c1c7feeab882263fc493a9d5a5b2ddd71b54826cdf65d8d17a76126b260a49f2',
  );

  static const de442 = EphemerisKernel(
    id: 'de442',
    fileName: 'de442.bsp',
    title: 'DE442',
    coverage: '1550 – 2650',
    sizeLabel: 'ca. 115 MB',
    url: 'https://ssd.jpl.nasa.gov/ftp/eph/planets/bsp/de442.bsp',
    sha256: '8d5001fab315eeff222cc51f7cf7ffcdb43fb38fb9ac73ff09e09a5b361fd388',
  );

  static const available = [de440s, de442];
}

class EphemerisDownloadService {
  EphemerisDownloadService({
    Future<Directory> Function()? supportDirectoryProvider,
    HttpClient Function()? httpClientFactory,
    Future<File> Function(File source, String targetPath)? fileRenamer,
  })  : _supportDirectoryProvider =
            supportDirectoryProvider ?? getApplicationSupportDirectory,
        _httpClientFactory = httpClientFactory ?? HttpClient.new,
        _fileRenamer = fileRenamer ?? ((source, path) => source.rename(path));

  final Future<Directory> Function() _supportDirectoryProvider;
  final HttpClient Function() _httpClientFactory;
  final Future<File> Function(File source, String targetPath) _fileRenamer;

  Future<File> _fileFor(EphemerisKernel kernel) async {
    final root = await _supportDirectoryProvider();
    final directory = Directory('${root.path}/ephemerides');
    await directory.create(recursive: true);
    return File('${directory.path}/${kernel.fileName}');
  }

  Future<String?> installedPath(EphemerisKernel kernel) async {
    final file = await _fileFor(kernel);
    final backup = File('${file.path}.bak');

    // Recover an interrupted replacement before checking the active file.
    if (!await file.exists() && await backup.exists()) {
      await _fileRenamer(backup, file.path);
    }
    if (!await file.exists()) return null;

    final actual = await _sha256(file);
    if (actual == kernel.sha256) {
      if (await backup.exists()) await backup.delete();
      return file.path;
    }

    // If the new file was damaged during an interrupted replacement, retain
    // the previous verified copy whenever it is still available.
    if (await backup.exists() && await _sha256(backup) == kernel.sha256) {
      await file.delete();
      await _fileRenamer(backup, file.path);
      return file.path;
    }

    await file.delete();
    if (await backup.exists()) await backup.delete();
    return null;
  }

  Future<String> download(
    EphemerisKernel kernel, {
    required void Function(int received, int total) onProgress,
  }) async {
    final target = await _fileFor(kernel);
    final temporary = File('${target.path}.part');
    final client = _httpClientFactory()
      ..connectionTimeout = const Duration(seconds: 30);
    try {
      final request = await client.getUrl(Uri.parse(kernel.url));
      request.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
      final response = await request.close();
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('JPL-Server antwortet mit HTTP ${response.statusCode}.');
      }
      final total = response.contentLength;
      var received = 0;
      final sink = temporary.openWrite();
      try {
        await for (final chunk in response) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(received, total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (total > 0 && received != total) {
        throw const FormatException('Der Download ist unvollständig.');
      }
      final actual = await _sha256(temporary);
      if (actual != kernel.sha256) {
        throw const FormatException(
          'Die SHA-256-Prüfung ist fehlgeschlagen. Die Datei wurde verworfen.',
        );
      }
      // Validate/recover any previous version before starting the swap.
      await installedPath(kernel);
      final backup = File('${target.path}.bak');
      if (await target.exists()) await _fileRenamer(target, backup.path);
      try {
        await _fileRenamer(temporary, target.path);
      } catch (_) {
        // Restore the previous file if promotion of the verified download fails.
        if (!await target.exists() && await backup.exists()) {
          await _fileRenamer(backup, target.path);
        }
        rethrow;
      }
      if (await backup.exists()) await backup.delete();
      return target.path;
    } catch (_) {
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    } finally {
      client.close(force: true);
    }
  }


  /// Imports a selected file stream without loading the large kernel into memory.
  /// The existing installed kernel is kept until the imported file passes SHA-256.
  Future<String> importStream(
    EphemerisKernel kernel,
    Stream<List<int>> bytes, {
    required void Function(int received, int total) onProgress,
    int total = -1,
  }) async {
    final target = await _fileFor(kernel);
    final temporary = File('${target.path}.part');
    var received = 0;
    try {
      final sink = temporary.openWrite();
      try {
        await for (final chunk in bytes) {
          sink.add(chunk);
          received += chunk.length;
          onProgress(received, total);
        }
        await sink.flush();
      } finally {
        await sink.close();
      }

      if (total > 0 && received != total) {
        throw const FormatException('Die importierte Datei ist unvollständig.');
      }
      final actual = await _sha256(temporary);
      if (actual != kernel.sha256) {
        throw const FormatException(
          'Die SHA-256-Prüfung ist fehlgeschlagen. Die importierte Datei passt nicht zu dieser Ephemeride.',
        );
      }

      await installedPath(kernel);
      final backup = File('${target.path}.bak');
      if (await target.exists()) await _fileRenamer(target, backup.path);
      try {
        await _fileRenamer(temporary, target.path);
      } catch (_) {
        if (!await target.exists() && await backup.exists()) {
          await _fileRenamer(backup, target.path);
        }
        rethrow;
      }
      if (await backup.exists()) await backup.delete();
      return target.path;
    } catch (_) {
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    }
  }

  /// Exports a verified installed kernel to an Android SAF directory.
  /// The file is copied in chunks so large kernels never need to fit in RAM.
  Future<void> exportToSafDirectory(
    EphemerisKernel kernel,
    String directoryUri, {
    required void Function(int copied, int total) onProgress,
  }) async {
    final installed = await installedPath(kernel);
    if (installed == null) {
      throw StateError('${kernel.title} ist nicht lokal vorhanden oder die Prüfsumme ist ungültig.');
    }

    final source = File(installed);
    final total = await source.length();
    final saf = SafStream();
    final output = await saf.startWriteStream(
      directoryUri,
      kernel.fileName,
      'application/octet-stream',
      overwrite: true,
    );

    var copied = 0;
    var closed = false;
    try {
      await for (final chunk in source.openRead()) {
        await saf.writeChunk(output.session, Uint8List.fromList(chunk));
        copied += chunk.length;
        onProgress(copied, total);
      }
      await saf.endWriteStream(output.session);
      closed = true;
      if (copied != total) {
        throw const FormatException('Der Export ist unvollständig.');
      }
    } finally {
      if (!closed) {
        await saf.endWriteStream(output.session);
      }
    }
  }

  Future<void> delete(EphemerisKernel kernel) async {
    final file = await _fileFor(kernel);
    final temporary = File('${file.path}.part');
    if (await file.exists()) await file.delete();
    if (await temporary.exists()) await temporary.delete();
  }

  Future<String> _sha256(File file) async =>
      (await sha256.bind(file.openRead()).first).toString();
}
