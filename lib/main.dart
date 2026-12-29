import 'package:flutter/material.dart';
import 'package:flutter_gemini/flutter_gemini.dart';

import 'consts.dart';
import 'pages/home_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (geminiApiKey.isEmpty) {
    throw StateError(
      'GEMINI_API_KEY is required. Pass --dart-define=GEMINI_API_KEY=your_key',
    );
  }
  Gemini.init(
    apiKey: geminiApiKey,
    // Avoids an extra listModels() network call and keeps the chosen
    // vision-capable model instead of an arbitrary "latest" model.
    disableAutoUpdateModelName: true,
    enableDebugging: false,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Plant Scan AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}
