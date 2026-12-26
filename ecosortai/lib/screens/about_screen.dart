import 'package:material_ui/material_ui.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const _techStack = [
    'Flutter',
    'Dart',
    'TensorFlow Lite',
    'EfficientNetV2B0',
    'SQLite',
    'On-Device',
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('About EcoSort AI')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: cs.primary.withValues(alpha: 0.12),
                        child: ClipOval(
                          child: Image.asset(
                            'assets/icon/app_icon.png',
                            width: 56,
                            height: 56,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'EcoSort AI',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Version 1.0.0 · Offline Waste Classifier',
                        style: TextStyle(
                          fontSize: 13,
                          color: Color(0xFF5A6E63),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'An offline Flutter application that classifies household waste into 6 categories directly on your phone and gives actionable disposal guidance.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 14, height: 1.45),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Model Benchmark Card
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.memory, color: Color(0xFF1B8A5A)),
                          SizedBox(width: 8),
                          Text(
                            'Model & Evaluation',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 12),
                      _SpecRow('Architecture', 'EfficientNetV2B0 (FP16 TFLite)'),
                      _SpecRow('Model Size', '11.34 MB'),
                      _SpecRow('Input', '224 × 224 RGB (center crop)'),
                      _SpecRow('Categories', '6 classes (incl. Other)'),
                      _SpecRow('Test Accuracy', '89.51% (4,261 images)'),
                      _SpecRow('Macro / Weighted F1', '0.8904 / 0.8955'),
                      _SpecRow('FP32 vs FP16 Match', '99.98% top-1 agreement'),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Smart Guardrails Card
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.tips_and_updates_outlined,
                            color: Color(0xFF00838F),
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Confidence & Guardrails',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: 8),
                      Text(
                        '• ≥ 70%: High-confidence direct bin result\n'
                            '• 50–69%: Shows Top-2 suggestions for confirmation\n'
                            '• < 50%: Prompts a clearer retake\n'
                            '• Clear plastic vs. glass check: 2D photos of transparent items can look identical, so the app offers a quick 1-tap disambiguation card.',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.5,
                          color: Color(0xFF42564B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Tech Stack
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Tech Stack',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final item in _techStack)
                            Chip(
                              label: Text(item),
                              backgroundColor:
                              cs.primary.withValues(alpha: 0.09),
                              side: BorderSide.none,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 14),

              // Developer Info
              const Card(
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(0xFFE5F2EB),
                    child: Icon(Icons.person_outline, color: Color(0xFF156E49)),
                  ),
                  title: Text(
                    'Muhammad Faizan Ashraf',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'BSCS-5B · Institute of Space Technology (KICSIT)',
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

class _SpecRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 5,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF5A6E63),
              ),
            ),
          ),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Color(0xFF183024),
              ),
            ),
          ),
        ],
      ),
    );
  }
}