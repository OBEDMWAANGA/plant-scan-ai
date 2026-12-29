import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:image_picker/image_picker.dart';

import 'package:gemini_chat_app_tutorial/main.dart';
import 'package:gemini_chat_app_tutorial/pages/home_page.dart';
import 'package:gemini_chat_app_tutorial/services/disease_detector.dart';

final Uint8List _samplePng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

class _FakePhotoPicker extends PhotoPicker {
  _FakePhotoPicker({this.shouldFail = false});

  final bool shouldFail;

  @override
  Future<XFile?> pickImage(ImageSource source) async {
    if (shouldFail) throw Exception('Permission denied');
    return XFile.fromData(
      _samplePng,
      name: 'leaf.png',
      mimeType: 'image/png',
    );
  }
}

class _FakeDetector extends DiseaseDetector {
  _FakeDetector({this.error});

  static const String detection = 'Northern corn leaf blight';
  final Object? error;
  int callCount = 0;

  @override
  Future<String> detect(Uint8List imageBytes) async {
    callCount++;
    if (error != null) throw error!;
    return detection;
  }
}

void _mockConnectivity(List<String> results) {
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
    if (call.method == 'check') return results;
    return null;
  });
}

Widget _buildTestApp({
  required DiseaseDetector detector,
  required PhotoPicker photoPicker,
}) {
  return MaterialApp(
    home: HomePage(detector: detector, photoPicker: photoPicker),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('renders initial UI with Detect disabled', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Plant Scan AI'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Upload image to detect'), findsOneWidget);

    final detectButton =
        tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Detect'));
    expect(detectButton.onPressed, isNull);
  });

  testWidgets('picks a photo and displays the detection result', (tester) async {
    _mockConnectivity(['wifi']);
    final detector = _FakeDetector();

    await tester.pumpWidget(_buildTestApp(
      detector: detector,
      photoPicker: _FakePhotoPicker(),
    ));

    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    expect(find.text('Upload image to detect'), findsNothing);

    await tester.tap(find.text('Detect'));
    await tester.pumpAndSettle();

    expect(detector.callCount, 1);
    expect(find.text('Disease Detection Result'), findsOneWidget);
    expect(find.text('Northern corn leaf blight'), findsOneWidget);

    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(find.text('Disease Detection Result'), findsNothing);
  });

  testWidgets('shows an error message when detection fails', (tester) async {
    _mockConnectivity(['wifi']);
    final detector = _FakeDetector(
      error: const DiseaseDetectionException(
        'Gemini API denied access. Check that your API key is valid and enabled.',
      ),
    );

    await tester.pumpWidget(_buildTestApp(
      detector: detector,
      photoPicker: _FakePhotoPicker(),
    ));

    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detect'));
    await tester.pumpAndSettle();

    expect(
      find.text('Gemini API denied access. Check that your API key is valid and enabled.'),
      findsOneWidget,
    );
    expect(find.text('Analyzing leaf...'), findsNothing);
  });

  testWidgets('does not call the detector when offline', (tester) async {
    _mockConnectivity(['none']);
    final detector = _FakeDetector();

    await tester.pumpWidget(_buildTestApp(
      detector: detector,
      photoPicker: _FakePhotoPicker(),
    ));

    await tester.tap(find.text('Gallery'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Detect'));
    await tester.pumpAndSettle();

    expect(detector.callCount, 0);
    expect(
      find.text('No internet connection. Please connect to the internet.'),
      findsOneWidget,
    );
  });

  testWidgets('shows an error when image picking fails', (tester) async {
    _mockConnectivity(['wifi']);

    await tester.pumpWidget(_buildTestApp(
      detector: _FakeDetector(),
      photoPicker: _FakePhotoPicker(shouldFail: true),
    ));

    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();

    expect(
      find.text('Could not open the image. Check app permissions and try again.'),
      findsOneWidget,
    );
  });

  test('concatenates text parts and ignores binary parts', () {
    final candidate = Candidates(
      content: Content(parts: [
        TextPart('Cassava '),
        Part.bytes(Uint8List.fromList([1, 2, 3])),
        TextPart('mosaic disease'),
      ]),
    );

    expect(
      GeminiDiseaseDetector.extractDetectionText(candidate),
      'Cassava mosaic disease',
    );
    expect(GeminiDiseaseDetector.extractDetectionText(null), isEmpty);
  });
}
