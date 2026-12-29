/// Gemini API key used by Plant Scan AI.
///
/// Must be supplied at build/run time (never commit a real key to source):
///
///   flutter run --dart-define=GEMINI_API_KEY=your_api_key
const String geminiApiKey = String.fromEnvironment('GEMINI_API_KEY');

/// Vision-capable model used for leaf disease detection.
const String kGeminiModel = 'models/gemini-3.5-flash-lite';

/// Prompt sent alongside the leaf image.
const String kDetectionPrompt =
    'Identify the disease in this plant using one to four words. '
    'Only detect leaves of the following crops: maize, soybean and cassava. '
    "If the image is not one of those leaves, say 'Image Not Recognized'.";
