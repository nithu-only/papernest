import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:pocketvault/features/document/data/document.dart';

class ScannerScreen extends ConsumerStatefulWidget {
  const ScannerScreen({super.key});

  @override
  ConsumerState<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends ConsumerState<ScannerScreen> {
  final _picker = ImagePicker();
  bool _processing = false;
  String? _scannedPath;
  String? _ocrResult;

  Future<void> _capture(ImageSource source) async {
    try {
      final img = await _picker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 2048,
        maxHeight: 2048,
      );
      if (img == null) return;

      setState(() {
        _processing = true;
        _scannedPath = img.path;
      });

      // Run OCR
      final result = await _runOcr(img.path);
      setState(() {
        _ocrResult = result;
        _processing = false;
      });
    } catch (e) {
      setState(() => _processing = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<String> _runOcr(String path) async {
    try {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      final inputImage = InputImage.fromFilePath(path);
      final result = await recognizer.processImage(inputImage);
      await recognizer.close();
      return result.text;
    } catch (_) {
      return '';
    }
  }

  void _proceed() {
    if (_scannedPath == null) return;
    context.push('/add-document', extra: {
      'filePath': _scannedPath,
      'category': null,
      'ocrText': _ocrResult,
      'isScanned': true,
      'isCameraCapture': true,
    });
  }

  void _reset() {
    setState(() {
      _scannedPath = null;
      _ocrResult = null;
      _processing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan Document'),
        actions: [
          if (_scannedPath != null)
            TextButton(
              onPressed: _proceed,
              child: const Text('Proceed'),
            ),
        ],
      ),
      body: _scannedPath == null
          ? _ScanOptions(
              onCamera: () => _capture(ImageSource.camera),
              onGallery: () => _capture(ImageSource.gallery),
            )
          : _processing
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Processing document...',
                          style: TextStyle(fontSize: 15)),
                    ],
                  ),
                )
              : _Preview(
                  path: _scannedPath!,
                  ocrText: _ocrResult,
                  onRetake: _reset,
                  onProceed: _proceed,
                ),
    );
  }
}

class _ScanOptions extends StatelessWidget {
  final VoidCallback onCamera;
  final VoidCallback onGallery;

  const _ScanOptions({required this.onCamera, required this.onGallery});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 32),
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: scheme.primary.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.document_scanner_outlined,
              size: 48,
              color: scheme.primary,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Add Document',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose how you want to add your document.\nOCR will automatically extract text.',
            style: TextStyle(
              fontSize: 14,
              color: scheme.onSurface.withOpacity(0.5),
              height: 1.5,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 48),
          _ScanOption(
            icon: Icons.camera_alt_outlined,
            title: 'Use Camera',
            subtitle: 'Scan a physical document with your camera',
            color: scheme.primary,
            onTap: onCamera,
          ),
          const SizedBox(height: 14),
          _ScanOption(
            icon: Icons.photo_library_outlined,
            title: 'Import from Gallery',
            subtitle: 'Choose an image from your photo gallery',
            color: const Color(0xFF00897B),
            onTap: onGallery,
          ),
          const SizedBox(height: 14),
          _ScanOption(
            icon: Icons.picture_as_pdf_outlined,
            title: 'Import PDF',
            subtitle: 'Select a PDF file from storage',
            color: const Color(0xFFE53935),
            onTap: onGallery, // same picker for now
          ),
        ],
      ),
    );
  }
}

class _ScanOption extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ScanOption({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1A1D26) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? const Color(0xFF2A2D38) : const Color(0xFFE8ECF4),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context)
                          .colorScheme
                          .onSurface
                          .withOpacity(0.5),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right,
              color:
                  Theme.of(context).colorScheme.onSurface.withOpacity(0.3),
            ),
          ],
        ),
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  final String path;
  final String? ocrText;
  final VoidCallback onRetake;
  final VoidCallback onProceed;

  const _Preview({
    required this.path,
    required this.ocrText,
    required this.onRetake,
    required this.onProceed,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final file = File(path);

    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              file.existsSync()
                  ? InteractiveViewer(
                      child: Image.file(file, fit: BoxFit.contain),
                    )
                  : const Center(
                      child: Icon(Icons.broken_image, size: 80)),
            ],
          ),
        ),
        if (ocrText != null && ocrText!.isNotEmpty)
          Container(
            height: 80,
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            color: scheme.primary.withOpacity(0.06),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.text_fields,
                        size: 14, color: scheme.primary),
                    const SizedBox(width: 4),
                    Text(
                      'OCR text detected',
                      style: TextStyle(
                          fontSize: 11,
                          color: scheme.primary,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: Text(
                    ocrText!,
                    style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurface.withOpacity(0.6)),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onRetake,
                  icon: const Icon(Icons.replay_outlined),
                  label: const Text('Retake'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: onProceed,
                  icon: const Icon(Icons.check),
                  label: const Text('Use This'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
