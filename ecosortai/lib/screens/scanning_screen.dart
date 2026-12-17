import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/classification_service.dart';
import 'result_screen.dart';

class ScanningScreen extends StatefulWidget {
  const ScanningScreen({super.key});

  @override
  State<ScanningScreen> createState() => _ScanningScreenState();
}

class _ScanningScreenState extends State<ScanningScreen> {
  final ClassificationService _classifier = ClassificationService();
  final ImagePicker _imagePicker = ImagePicker();

  bool _isClassifying = false;
  bool _modelReady = false;
  String? _modelError;
  XFile? _selectedImage;

  @override
  void initState() {
    super.initState();
    _warmupModel();
  }

  Future<void> _warmupModel() async {
    try {
      await _classifier.loadModel();
      if (!mounted) return;
      setState(() {
        _modelReady = true;
        _modelError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _modelReady = false;
        _modelError = '$e';
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 90,
        maxWidth: 1400,
      );
      if (image == null || !mounted) return;
      setState(() => _selectedImage = image);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open image source: $e')),
      );
    }
  }

  Future<void> _classifyWaste() async {
    if (_selectedImage == null || _isClassifying) return;

    setState(() => _isClassifying = true);
    try {
      final file = File(_selectedImage!.path);
      final result = await _classifier.classifyImage(file);

      if (!mounted) return;
      setState(() {
        _modelReady = true;
        _modelError = null;
      });

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ResultScreen(
            imageFile: file,
            result: result,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Classification failed: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isClassifying = false);
      }
    }
  }

  @override
  void dispose() {
    _classifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasImage = _selectedImage != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Scan Waste')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Model readiness pill
              Align(
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _modelError != null
                        ? Colors.red.withValues(alpha: 0.1)
                        : cs.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _modelError != null
                            ? Icons.error_outline
                            : _modelReady
                            ? Icons.check_circle_outline
                            : Icons.hourglass_top,
                        size: 16,
                        color: _modelError != null ? Colors.red : cs.primary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          _modelError != null
                              ? 'Model load issue — will retry on classify'
                              : _modelReady
                              ? 'Model ready · 6 classes · Offline'
                              : 'Preparing offline model...',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: _modelError != null
                                ? Colors.red.shade800
                                : cs.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Square Preview Frame (matches center square crop sent to model)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 340),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: hasImage
                              ? cs.primary.withValues(alpha: 0.5)
                              : const Color(0xFFD0DDD4),
                          width: 2,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (!hasImage)
                            Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 78,
                                  height: 78,
                                  decoration: BoxDecoration(
                                    color: cs.primary.withValues(alpha: 0.1),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.center_focus_strong,
                                    size: 40,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                const Text(
                                  'Add a waste photo',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 24),
                                  child: Text(
                                    'Center one item inside this square frame',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF5A6E63),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            Image.file(
                              File(_selectedImage!.path),
                              fit: BoxFit.cover,
                            ),
                          // Subtle viewfinder corner guides
                          const IgnorePointer(
                            child: Padding(
                              padding: EdgeInsets.all(14),
                              child: _CornerFrame(),
                            ),
                          ),
                          if (_isClassifying)
                            Container(
                              color: Colors.black.withValues(alpha: 0.45),
                              child: const Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  CircularProgressIndicator(
                                    color: Colors.white,
                                  ),
                                  SizedBox(height: 14),
                                  Text(
                                    'Analyzing on device...',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Image source buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isClassifying
                          ? null
                          : () => _pickImage(ImageSource.camera),
                      icon: const Icon(Icons.camera_alt),
                      label: const Text('Camera'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isClassifying
                          ? null
                          : () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Gallery'),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              // Classify button
              FilledButton.icon(
                onPressed:
                (!hasImage || _isClassifying) ? null : _classifyWaste,
                icon: _isClassifying
                    ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  _isClassifying ? 'Classifying...' : 'Classify Waste',
                ),
              ),

              if (hasImage && !_isClassifying) ...[
                const SizedBox(height: 6),
                Center(
                  child: TextButton.icon(
                    onPressed: () => setState(() => _selectedImage = null),
                    icon: const Icon(Icons.close, size: 18),
                    label: const Text('Remove Image'),
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Compact Tips Card
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.tips_and_updates_outlined,
                            size: 18,
                            color: Color(0xFF1B8A5A),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Tips for best accuracy',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        '• Scan one item at a time inside the square\n'
                            '• Use bright lighting and a plain background\n'
                            '• Keep glossy or clear bottles steady to reduce glare',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF475C51),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CornerFrame extends StatelessWidget {
  const _CornerFrame();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _CornerFramePainter());
  }
}

class _CornerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const len = 24.0;
    const radius = 12.0;
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.78)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, radius)
        ..quadraticBezierTo(0, 0, radius, 0)
        ..lineTo(len, 0),
      paint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, 0)
        ..lineTo(size.width - radius, 0)
        ..quadraticBezierTo(size.width, 0, size.width, radius)
        ..lineTo(size.width, len),
      paint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - len)
        ..lineTo(0, size.height - radius)
        ..quadraticBezierTo(0, size.height, radius, size.height)
        ..lineTo(len, size.height),
      paint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - len, size.height)
        ..lineTo(size.width - radius, size.height)
        ..quadraticBezierTo(
          size.width,
          size.height,
          size.width,
          size.height - radius,
        )
        ..lineTo(size.width, size.height - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}