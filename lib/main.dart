import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import 'package:http/http.dart' as http;

import 'package:image_picker/image_picker.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    const primary = Color(0xFF1E473A);

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Identity Verification',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primary,
          primary: primary,
          surface: const Color(0xFFF7F9F7),
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F9F7),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF7F9F7),
          foregroundColor: primary,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0xFFE7ECE8)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            textStyle: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      home: const KycTestPage(),
    );
  }
}

class KycTestPage extends StatefulWidget {
  const KycTestPage({super.key});

  @override
  State<KycTestPage> createState() => _KycTestPageState();
}

class _KycTestPageState extends State<KycTestPage> {
  XFile? _cnicFront;
  XFile? _selfie;

  Uint8List? _cnicBytes;
  Uint8List? _selfieBytes;

  String _result =
      'Your verification response will appear here after you run the test.';

  bool _loading = false;
  bool? _requestSucceeded;

  static const _url = 'http://10.42.2.28:8010/v1/verify';

  Future<void> _pick({
    required bool isCnic,
    required ImageSource source,
  }) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        imageQuality: 90,
      );

      if (picked == null) return;

      final bytes = await picked.readAsBytes();

      if (!mounted) return;

      setState(() {
        if (isCnic) {
          _cnicFront = picked;
          _cnicBytes = bytes;
        } else {
          _selfie = picked;
          _selfieBytes = bytes;
        }
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to select image: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _removeImage(bool isCnic) {
    setState(() {
      if (isCnic) {
        _cnicFront = null;
        _cnicBytes = null;
      } else {
        _selfie = null;
        _selfieBytes = null;
      }
    });
  }

  Future<void> _runTest() async {
    if (_cnicFront == null ||
        _selfie == null ||
        _cnicBytes == null ||
        _selfieBytes == null) {
      setState(() {
        _result = 'Please select both the CNIC front image and a selfie.';
        _requestSucceeded = false;
      });
      return;
    }

    setState(() {
      _loading = true;
      _result = 'Sending images to the verification service...';
      _requestSucceeded = null;
    });

    try {
      final request = http.MultipartRequest('POST', Uri.parse(_url))
        ..fields['return_crops'] = 'true'
        ..files.add(
          http.MultipartFile.fromBytes(
            'cnic_front',
            _cnicBytes!,
            filename: _cnicFront!.name,
          ),
        )
        ..files.add(
          http.MultipartFile.fromBytes(
            'selfie',
            _selfieBytes!,
            filename: _selfie!.name,
          ),
        );

      final streamedResponse = await request.send().timeout(
        const Duration(seconds: 90),
      );

      final body = await streamedResponse.stream.bytesToString().timeout(
        const Duration(seconds: 90),
      );

      if (!mounted) return;

      setState(() {
        _result = 'HTTP ${streamedResponse.statusCode}\n\n${_pretty(body)}';
        _requestSucceeded =
            streamedResponse.statusCode >= 200 &&
            streamedResponse.statusCode < 300;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _result = 'Request failed\n\n$e';
        _requestSucceeded = false;
      });
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  String _pretty(String raw) {
    try {
      final formatted = const JsonEncoder.withIndent(
        '  ',
      ).convert(jsonDecode(raw));

      if (formatted.length > 3000) {
        return '${formatted.substring(0, 3000)}\n\n'
            'Response truncated for display. '
            'Original response: ${formatted.length} characters.';
      }

      return formatted;
    } catch (_) {
      if (raw.length > 3000) {
        return '${raw.substring(0, 3000)}\n\nResponse truncated.';
      }

      return raw;
    }
  }

  Widget _imageCard({
    required String title,
    required String subtitle,
    required String badge,
    required IconData icon,
    required XFile? file,
    required Uint8List? bytes,
    required bool isCnic,
  }) {
    final hasImage = file != null && bytes != null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 46,
                  width: 46,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2ED),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: const Color(0xFF1E473A), size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF24352B),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF778279),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: hasImage
                        ? const Color(0xFFE3F4E9)
                        : const Color(0xFFF0F2F0),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    hasImage ? 'Ready' : badge,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: hasImage
                          ? const Color(0xFF21683C)
                          : const Color(0xFF667168),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 185,
                width: double.infinity,
                color: const Color(0xFFF3F6F3),
                child: hasImage
                    ? Image.memory(
                        bytes,
                        fit: BoxFit.contain,
                        width: double.infinity,
                        errorBuilder: (context, error, stackTrace) {
                          return const Center(
                            child: Text('Unable to preview image'),
                          );
                        },
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, size: 42, color: const Color(0xFF9BA89E)),
                          const SizedBox(height: 10),
                          const Text(
                            'No image selected',
                            style: TextStyle(
                              color: Color(0xFF7A867D),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Capture or upload an image',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF929C94),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            if (hasImage) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(
                    Icons.check_circle,
                    color: Color(0xFF27834A),
                    size: 17,
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      file.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF58665B),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: _loading ? null : () => _removeImage(isCnic),
                    child: const Text('Remove'),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () =>
                              _pick(isCnic: isCnic, source: ImageSource.camera),
                    icon: const Icon(Icons.camera_alt_outlined, size: 19),
                    label: const Text('Camera'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E473A),
                      minimumSize: const Size(0, 46),
                      side: const BorderSide(color: Color(0xFFD9E3DB)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _loading
                        ? null
                        : () => _pick(
                            isCnic: isCnic,
                            source: ImageSource.gallery,
                          ),
                    icon: const Icon(Icons.photo_library_outlined, size: 19),
                    label: const Text('Gallery'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF1E473A),
                      minimumSize: const Size(0, 46),
                      side: const BorderSide(color: Color(0xFFD9E3DB)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final resultColor = _requestSucceeded == true
        ? const Color(0xFF237644)
        : _requestSucceeded == false
        ? const Color(0xFFB54736)
        : const Color(0xFF1E473A);

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.verified_user_outlined, size: 25),
            SizedBox(width: 10),
            Text(
              'Identity Verification',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E473A),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.shield_outlined,
                      color: Color(0xFFD8E8D9),
                      size: 34,
                    ),
                    SizedBox(height: 15),
                    Text(
                      'Verify your identity',
                      style: TextStyle(
                        fontSize: 23,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Upload your CNIC and take a selfie to '
                      'test the identity verification service.',
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.6,
                        color: Color(0xFFD9E5DD),
                      ),
                    ),
                    SizedBox(height: 18),
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline,
                          color: Color(0xFFD9E5DD),
                          size: 16,
                        ),
                        SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            'Use a clear, well-lit image',
                            style: TextStyle(fontSize: 12, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Text(
                'Required documents',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF24352B),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Provide both images to continue.',
                style: TextStyle(fontSize: 13, color: Color(0xFF778279)),
              ),
              const SizedBox(height: 16),
              _imageCard(
                title: 'CNIC front side',
                subtitle: 'Keep all text and the portrait visible',
                badge: 'Required',
                icon: Icons.badge_outlined,
                file: _cnicFront,
                bytes: _cnicBytes,
                isCnic: true,
              ),
              const SizedBox(height: 16),
              _imageCard(
                title: 'Selfie photograph',
                subtitle: 'Face the camera with good lighting',
                badge: 'Required',
                icon: Icons.face_retouching_natural,
                file: _selfie,
                bytes: _selfieBytes,
                isCnic: false,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: _loading ? null : _runTest,
                icon: _loading
                    ? const SizedBox(
                        height: 19,
                        width: 19,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.verified_outlined),
                label: Text(
                  _loading ? 'Verifying images...' : 'Run Verification',
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                'Both images will be sent to the configured API.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 11, color: Color(0xFF778279)),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'API response',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF24352B),
                      ),
                    ),
                  ),
                  if (_requestSucceeded != null)
                    Icon(
                      _requestSucceeded!
                          ? Icons.check_circle
                          : Icons.error_outline,
                      color: resultColor,
                      size: 21,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: _requestSucceeded == null
                        ? const Color(0xFFE4EAE5)
                        : resultColor.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _loading
                              ? Icons.sync
                              : _requestSucceeded == true
                              ? Icons.check_circle_outline
                              : _requestSucceeded == false
                              ? Icons.info_outline
                              : Icons.terminal,
                          size: 19,
                          color: resultColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _loading
                              ? 'Processing'
                              : _requestSucceeded == true
                              ? 'HTTP request successful'
                              : _requestSucceeded == false
                              ? 'Request needs attention'
                              : 'Waiting for response',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: resultColor,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_loading) ...[
                      const LinearProgressIndicator(color: Color(0xFF1E473A)),
                      const SizedBox(height: 12),
                    ],
                    SelectableText(
                      _result,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 12,
                        height: 1.6,
                        color: Color(0xFF455349),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Center(
                child: Text(
                  'CNIC & Selfie Verification • Test Environment',
                  style: TextStyle(fontSize: 11, color: Color(0xFF8A958C)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
