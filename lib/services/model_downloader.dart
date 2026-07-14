import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// Supported speech engine types.
enum SpeechEngineType {
  localSenseVoice,
  // Future: baidu, iflytek etc.
}

/// Tracks download progress.
class DownloadProgress {
  final int received;
  final int total;
  final double fraction;
  DownloadProgress(this.received, this.total)
      : fraction = total > 0 ? received / total : 0.0;
}

/// Downloads and manages speech recognition model files.
class ModelDownloader {
  static const String _modelUrl =
      'https://github.com/k2-fsa/sherpa-onnx/releases/download/asr-models/sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17.tar.bz2';

  static const String _modelDirName =
      'sherpa-onnx-sense-voice-zh-en-ja-ko-yue-2024-07-17';
  static const String _localDirName = 'sense-voice-model';

  /// Check if the model is already downloaded and extracted.
  /// Verifies that the key model files actually exist, not just the directory.
  static Future<bool> isModelReady() async {
    final dir = await _getModelDir();
    if (!await dir.exists()) return false;
    final paths = await getModelPaths();
    return File(paths['model']!).existsSync() &&
        File(paths['tokens']!).existsSync();
  }

  /// Get the model directory path.
  static Future<Directory> _getModelDir() async {
    final appDir = await getApplicationDocumentsDirectory();
    return Directory(p.join(appDir.path, _localDirName));
  }

  /// Get model file paths. Only call after model is ready.
  static Future<Map<String, String>> getModelPaths() async {
    final dir = await _getModelDir();
    return {
      'model': p.join(dir.path, 'model.int8.onnx'),
      'tokens': p.join(dir.path, 'tokens.txt'),
    };
  }

  /// Download model with progress callback. Returns the extracted directory.
  static Future<Directory> downloadModel({
    required void Function(DownloadProgress) onProgress,
  }) async {
    final appDir = await getApplicationDocumentsDirectory();
    final cacheDir = Directory(p.join(appDir.path, '.download-cache'));
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }

    final zipPath = p.join(cacheDir.path, 'model.tar.bz2');
    final targetDir = Directory(p.join(appDir.path, _localDirName));

    // Download
    final client = http.Client();
    try {
      final request = http.Request('GET', Uri.parse(_modelUrl));
      final response = await client.send(request);
      final total = response.contentLength ?? 0;

      final file = File(zipPath);
      final sink = file.openWrite();
      int received = 0;

      await for (final chunk in response.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress(DownloadProgress(received, total));
      }
      await sink.close();
    } finally {
      client.close();
    }

    // Extract — keep screen on during this slow process
    await WakelockPlus.enable();
    try {
      if (await targetDir.exists()) {
        await targetDir.delete(recursive: true);
      }
      await targetDir.create(recursive: true);

      final result = await Process.run(
        'tar',
        ['xvf', zipPath, '-C', targetDir.path],
        runInShell: true,
      );
      if (result.exitCode != 0) {
        throw Exception('解压失败 (exit ${result.exitCode}): ${result.stderr}');
      }

      // Move files from nested dir to target
      final nestedDir = Directory(p.join(targetDir.path, _modelDirName));
      if (await nestedDir.exists()) {
        await for (final entity in nestedDir.list()) {
          await entity.rename(
              p.join(targetDir.path, p.basename(entity.path)));
        }
        await nestedDir.delete();
      }
    } catch (e) {
      // Clean up incomplete extraction on failure
      if (await targetDir.exists()) {
        await targetDir.delete(recursive: true);
      }
      rethrow;
    } finally {
      await WakelockPlus.disable();
    }

    // Cleanup
    if (await File(zipPath).exists()) {
      await File(zipPath).delete();
    }

    return targetDir;
  }

  /// Delete downloaded model to free space.
  static Future<void> deleteModel() async {
    final dir = await _getModelDir();
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  /// Get the total size of downloaded model in bytes. Returns 0 if not ready.
  static Future<int> getModelSize() async {
    final dir = await _getModelDir();
    if (!await dir.exists()) return 0;
    int total = 0;
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File) {
        total += await entity.length();
      }
    }
    return total;
  }

  /// Human-readable size string.
  static String formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }
}
