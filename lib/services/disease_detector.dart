import 'package:flutter/foundation.dart';
import 'package:flutter_gemini/flutter_gemini.dart';

import '../consts.dart';

/// A user-facing failure from leaf disease detection.
class DiseaseDetectionException implements Exception {
  const DiseaseDetectionException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Abstracts disease detection so the UI does not depend on the Gemini SDK.
abstract class DiseaseDetector {
  const DiseaseDetector();

  Future<String> detect(Uint8List imageBytes);
}

/// Detects crop leaf diseases using Gemini's vision models.
class GeminiDiseaseDetector extends DiseaseDetector {
  const GeminiDiseaseDetector({this.model = kGeminiModel});

  final String model;

  @override
  Future<String> detect(Uint8List imageBytes) async {
    if (imageBytes.isEmpty) {
      throw const DiseaseDetectionException('The selected image is empty.');
    }

    try {
      final candidates = await Gemini.instance.prompt(
        parts: [
          Part.text(kDetectionPrompt),
          Part.bytes(imageBytes),
        ],
        model: model,
      );
      final result = extractDetectionText(candidates);
      if (result.isEmpty) {
        throw const DiseaseDetectionException('No response received.');
      }
      return result;
    } on DiseaseDetectionException {
      rethrow;
    } catch (error) {
      debugPrint('Gemini detection failed: $error');
      throw DiseaseDetectionException(_friendlyMessage(error));
    }
  }

  /// Extracts the text response from a Gemini [Candidates] object.
  static String extractDetectionText(Candidates? candidate) {
    final parts = candidate?.content?.parts;
    if (parts == null || parts.isEmpty) return '';

    final buffer = StringBuffer();
    for (final part in parts) {
      if (part is TextPart) {
        buffer.write(part.text);
      }
    }
    return buffer.toString().trim();
  }

  static String _friendlyMessage(Object error) {
    final message = error.toString().toLowerCase();
    if (message.contains('403') || message.contains('permission denied')) {
      return 'Gemini API denied access. Check that your API key is valid and enabled.';
    }
    if (message.contains('401') || message.contains('api_key_invalid') ||
        message.contains('unauthorized')) {
      return 'Gemini API key is invalid. Check your configuration.';
    }
    if (message.contains('404')) {
      return 'Detection model is unavailable. Please try again later.';
    }
    if (message.contains('429') || message.contains('quota') ||
        message.contains('503') || message.contains('high demand') ||
        message.contains('unavailable')) {
      return 'Gemini is busy or rate limited. Please try again shortly.';
    }
    if (message.contains('socketexception') || message.contains('network') ||
        message.contains('timeout') || message.contains('connection')) {
      return 'Could not reach the detection service. Check your internet connection.';
    }
    return 'Detection failed. Please try again.';
  }
}
