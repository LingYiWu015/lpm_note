import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:record/record.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa_onnx;

import 'model_downloader.dart';

class SpeechService {
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _initialized = false;
  bool _listening = false;
  String? _error;
  sherpa_onnx.OfflineRecognizer? _recognizer;

  /// Whether the model files are downloaded and ready.
  static Future<bool> isModelReady() => ModelDownloader.isModelReady();

  bool get isAvailable => _initialized;
  bool get isListening => _listening;
  String? get error => _error;

  Future<bool> initialize() async {
    if (_initialized) return true;
    try {
      if (!await ModelDownloader.isModelReady()) {
        _error = '模型未下载，请在设置中下载语音模型';
        return false;
      }

      sherpa_onnx.initBindings();

      final paths = await ModelDownloader.getModelPaths();

      final senseVoice = sherpa_onnx.OfflineSenseVoiceModelConfig(
        model: paths['model']!,
        language: 'zh',
        useInverseTextNormalization: true,
      );

      final modelConfig = sherpa_onnx.OfflineModelConfig(
        senseVoice: senseVoice,
        tokens: paths['tokens']!,
        debug: false,
        numThreads: 2,
      );

      final config = sherpa_onnx.OfflineRecognizerConfig(
        model: modelConfig,
      );

      _recognizer = sherpa_onnx.OfflineRecognizer(config);
      _initialized = true;
    } catch (e) {
      _initialized = false;
      _error = '语音引擎初始化失败: $e';
      debugPrint('SherpaInitError: $e');
    }
    return _initialized;
  }

  Future<void> startListening({
    required Function(String) onPartialResult,
    required Function(String) onFinalResult,
    Function()? onDone,
  }) async {
    if (!_initialized || _listening) return;

    try {
      if (!await _audioRecorder.hasPermission()) {
        _error = '麦克风权限被拒绝';
        return;
      }

      const config = RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 16000,
        numChannels: 1,
      );

      final stream = await _audioRecorder.startStream(config);

      // Buffer audio data during recording
      final allSamples = <double>[];
      final chunkSize = 3200; // 0.2s at 16kHz

      stream.listen(
        (data) {
          final samples = _convertBytesToFloat32(Uint8List.fromList(data));
          allSamples.addAll(samples);

          // Every chunk, run streaming inference
          if (allSamples.length >= chunkSize &&
              allSamples.length % chunkSize < chunkSize) {
            _runInference(Float32List.fromList(allSamples), onPartialResult);
          }
        },
        onDone: () {
          // Final recognition on full audio
          if (allSamples.isNotEmpty) {
            final result = _runInference(
              Float32List.fromList(allSamples),
              null,
              finalResult: true,
            );
            if (result != null && result.isNotEmpty) {
              onFinalResult(result);
            }
          }
          _listening = false;
          onDone?.call();
        },
        onError: (e) {
          debugPrint('RecordError: $e');
          _listening = false;
          onDone?.call();
        },
        cancelOnError: false,
      );

      _listening = true;
    } catch (e) {
      _error = '启动语音识别失败: $e';
      debugPrint('SpeechStartError: $e');
      _listening = false;
    }
  }

  String? _runInference(
    Float32List samples,
    Function(String)? onPartial, {
    bool finalResult = false,
  }) {
    if (_recognizer == null) return null;

    try {
      final stream = _recognizer!.createStream();
      stream.acceptWaveform(samples: samples, sampleRate: 16000);
      _recognizer!.decode(stream);
      final result = _recognizer!.getResult(stream);
      final text = result.text.trim();
      stream.free();

      if (text.isNotEmpty) {
        if (finalResult && onPartial == null) {
          return text;
        } else if (!finalResult && onPartial != null) {
          onPartial(text);
        }
      }
      return null;
    } catch (e) {
      debugPrint('InferenceError: $e');
      return null;
    }
  }

  Future<void> stopListening() async {
    if (!_listening) return;
    await _audioRecorder.stop();
    _listening = false;
  }

  Float32List _convertBytesToFloat32(Uint8List bytes) {
    final result = Float32List(bytes.length ~/ 2);
    for (int i = 0; i < result.length; i++) {
      final sample = (bytes[i * 2] | (bytes[i * 2 + 1] << 8)).toSigned(16);
      result[i] = sample / 32768.0;
    }
    return result;
  }

  void dispose() {
    _recognizer?.free();
  }
}
