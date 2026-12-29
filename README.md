# Plant Scan AI

Flutter app for identifying diseases in **maize, soybean and cassava leaves** using the Gemini vision API.

## Setup

1. Install dependencies:

   ```bash
   flutter pub get
   ```

2. Provide your Gemini API key at build/run time (the key is never stored in source):

   ```bash
   flutter run --dart-define=GEMINI_API_KEY=your_gemini_api_key
   ```

   For a build:

   ```bash
   flutter build apk --dart-define=GEMINI_API_KEY=your_gemini_api_key
   flutter build web --dart-define=GEMINI_API_KEY=your_gemini_api_key
   ```

   For the hosted GitHub Pages demo, set `GEMINI_API_KEY` as a repository secret; the deploy workflow injects it at build time.

   > Note: static web builds embed the key in the compiled JavaScript, so restrict it by HTTP referrer (e.g. `https://<username>.github.io/*`) and set a quota in Google AI Studio. For secret-only usage, front the Gemini API with a small backend proxy.

## Usage

- Choose **Gallery** or **Camera** to select a leaf photo (resized to at most 1024×1024 for fast uploads).
- Tap **Detect** to send the image to Gemini and view the detected disease.

## Verification

```bash
flutter analyze
flutter test
```
