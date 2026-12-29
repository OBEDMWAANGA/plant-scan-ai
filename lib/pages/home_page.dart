import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/disease_detector.dart';

/// Wraps the platform image picker so the UI can be tested without a device.
abstract class PhotoPicker {
  const PhotoPicker();

  Future<XFile?> pickImage(ImageSource source);
}

/// Picks and downscales photos to keep memory and upload sizes small.
class DevicePhotoPicker extends PhotoPicker {
  DevicePhotoPicker({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<XFile?> pickImage(ImageSource source) {
    return _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
      requestFullMetadata: false,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    DiseaseDetector? detector,
    PhotoPicker? photoPicker,
  })  : _detector = detector,
        _photoPicker = photoPicker;

  final DiseaseDetector? _detector;
  final PhotoPicker? _photoPicker;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late final DiseaseDetector _detector =
      widget._detector ?? const GeminiDiseaseDetector();
  late final PhotoPicker _photoPicker =
      widget._photoPicker ?? DevicePhotoPicker();

  Uint8List? _imageBytes;
  bool _isProcessing = false;
  String? _errorMessage;

  bool get _canDetect => !_isProcessing && _imageBytes != null;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text('Plant Scan AI'),
        backgroundColor: Colors.green.shade700,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 16),
              _buildActionRow(),
              const SizedBox(height: 12),
              if (_errorMessage != null) _buildErrorBanner(),
              Expanded(child: _buildImagePreview()),
              const SizedBox(height: 12),
              _buildDetectButton(),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionRow() {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            icon: Icons.photo_library_outlined,
            label: 'Gallery',
            onPressed: _isProcessing
                ? null
                : () => _pickImage(ImageSource.gallery),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionButton(
            icon: Icons.camera_alt_outlined,
            label: 'Camera',
            onPressed: _isProcessing
                ? null
                : () => _pickImage(ImageSource.camera),
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon),
      label: Text(label, style: const TextStyle(fontSize: 16)),
      style: _buttonStyle(height: 52),
    );
  }

  Widget _buildErrorBanner() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.red.shade900,
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          leading: const Icon(Icons.error_outline, color: Colors.white),
          title: Text(
            _errorMessage!,
            style: const TextStyle(color: Colors.white, fontSize: 14),
          ),
          trailing: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            tooltip: 'Dismiss',
            onPressed: () => setState(() => _errorMessage = null),
          ),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }

  Widget _buildImagePreview() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: double.infinity,
        color: const Color(0xFF242424),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_imageBytes != null)
              Image.memory(
                _imageBytes!,
                fit: BoxFit.contain,
                cacheWidth: 1024,
                errorBuilder: (_, __, ___) => const Center(
                  child: Text(
                    'Could not display image',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
              )
            else
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.eco_outlined, size: 64, color: Colors.green.shade300),
                  const SizedBox(height: 16),
                  const Text(
                    'Upload image to detect',
                    style: TextStyle(fontSize: 18, color: Colors.white),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Maize · Soybean · Cassava',
                    style: TextStyle(fontSize: 14, color: Colors.white60),
                  ),
                ],
              ),
            if (_isProcessing)
              Container(
                color: Colors.black54,
                child: const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: Colors.greenAccent),
                      SizedBox(height: 16),
                      Text(
                        'Analyzing leaf...',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetectButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _canDetect ? _detectDisease : null,
        icon: const Icon(Icons.search),
        label: Text(
          _isProcessing ? 'Detecting...' : 'Detect',
          style: const TextStyle(fontSize: 20),
        ),
        style: _buttonStyle(height: 60),
      ),
    );
  }

  ButtonStyle _buttonStyle({required double height}) {
    return ElevatedButton.styleFrom(
      backgroundColor: Colors.green.shade700,
      foregroundColor: Colors.white,
      disabledBackgroundColor: Colors.green.shade900.withValues(alpha: 0.4),
      disabledForegroundColor: Colors.white54,
      minimumSize: Size(0, height),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    if (_isProcessing) return;
    try {
      final file = await _photoPicker.pickImage(source);
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;

      if (bytes.isEmpty) {
        setState(() {
          _errorMessage = 'The selected image is empty. Please choose another.';
        });
        return;
      }

      setState(() {
        _imageBytes = bytes;
        _errorMessage = null;
      });
    } catch (error) {
      debugPrint('Image picker failed: $error');
      if (!mounted) return;
      setState(() {
        _errorMessage =
            'Could not open the image. Check app permissions and try again.';
      });
    }
  }

  Future<bool> _hasInternetConnection() async {
    try {
      final results = await Connectivity().checkConnectivity();
      if (results.length == 1 && results.first == ConnectivityResult.none) {
        if (!mounted) return false;
        setState(() {
          _errorMessage = 'No internet connection. Please connect to the internet.';
        });
        return false;
      }
    } catch (error) {
      // On platforms without a connectivity implementation, let the detector
      // handle any network failure directly instead of blocking the request.
      debugPrint('Connectivity check unavailable: $error');
    }
    return true;
  }

  Future<void> _detectDisease() async {
    final bytes = _imageBytes;
    if (bytes == null || _isProcessing) return;
    if (!await _hasInternetConnection() || !mounted) return;

    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final result = await _detector.detect(bytes);
      if (!mounted) return;
      setState(() => _isProcessing = false);
      await _showResultDialog(result);
    } on DiseaseDetectionException catch (error) {
      debugPrint('Detection failed: ${error.message}');
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = error.message;
      });
    } catch (error, stackTrace) {
      debugPrint('Unexpected detection error: $error\n$stackTrace');
      if (!mounted) return;
      setState(() {
        _isProcessing = false;
        _errorMessage = 'Detection failed. Please try again.';
      });
    }
  }

  Future<void> _showResultDialog(String result) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Disease Detection Result'),
        content: Text(result),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
