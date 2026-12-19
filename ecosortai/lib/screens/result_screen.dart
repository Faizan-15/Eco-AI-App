import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../services/classification_service.dart';
import '../services/history_service.dart';
import '../utils/waste_info.dart';

class ResultScreen extends StatefulWidget {
  final File imageFile;
  final ClassificationResult result;

  const ResultScreen({
    super.key,
    required this.imageFile,
    required this.result,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late String _activeCategory;
  bool _userAdjusted = false;
  bool _isSaving = false;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _activeCategory = widget.result.category;
  }

  void _selectCategory(String category) {
    if (_isSaved || category == _activeCategory) return;
    setState(() {
      _activeCategory = category;
      _userAdjusted = category != widget.result.category;
    });
  }

  Future<void> _saveResult() async {
    if (_isSaving || _isSaved) return;

    setState(() => _isSaving = true);
    try {
      final confidenceToSave = widget.result.scoreFor(_activeCategory);
      await HistoryService.instance.saveScan(
        imageFile: widget.imageFile,
        category: _activeCategory,
        confidence: confidenceToSave,
      );

      if (!mounted) return;
      setState(() => _isSaved = true);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Saved ${WasteInfo.forCategory(_activeCategory).displayName} to history',
          ),
          backgroundColor: const Color(0xFF1B8A5A),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to save result: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final info = WasteInfo.forCategory(_activeCategory);
    final activeScore = widget.result.scoreFor(_activeCategory);
    final tier = widget.result.tier;
    final top2 = widget.result.secondBest;

    final Color badgeColor;
    final String badgeLabel;
    final IconData badgeIcon;
    if (_userAdjusted) {
      badgeColor = const Color(0xFF1565C0);
      badgeLabel = 'Confirmed by you';
      badgeIcon = Icons.check_circle_outline;
    } else {
      switch (tier) {
        case ConfidenceTier.high:
          badgeColor = const Color(0xFF2E7D32);
          badgeLabel = 'High confidence';
          badgeIcon = Icons.verified_outlined;
        case ConfidenceTier.medium:
          badgeColor = const Color(0xFFEF6C00);
          badgeLabel = 'Medium confidence';
          badgeIcon = Icons.help_outline;
        case ConfidenceTier.low:
          badgeColor = const Color(0xFFC62828);
          badgeLabel = 'Low confidence · Consider retaking';
          badgeIcon = Icons.warning_amber_rounded;
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Classification Result')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 6, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Cropped Square Photo Preview + Speed Tag
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 250),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.file(
                            widget.imageFile,
                            fit: BoxFit.cover,
                          ),
                          Positioned(
                            left: 10,
                            bottom: 10,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.speed,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Offline · ${widget.result.inferenceMs} ms',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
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
                ),
              ),

              const SizedBox(height: 16),

              // Main Prediction Card
              Card(
                color: info.color.withValues(alpha: 0.07),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                  side: BorderSide(color: info.color.withValues(alpha: 0.3)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: badgeColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(badgeIcon, size: 15, color: badgeColor),
                            const SizedBox(width: 5),
                            Text(
                              badgeLabel,
                              style: TextStyle(
                                color: badgeColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: info.color.withValues(alpha: 0.15),
                        child: Icon(info.icon, color: info.color, size: 30),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        info.displayName.toUpperCase(),
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          color: info.color,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${info.binName} · ${(activeScore * 100).toStringAsFixed(1)}%',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF283E33),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Low-confidence retake guidance
              if (!_userAdjusted && tier == ConfidenceTier.low) ...[
                const SizedBox(height: 12),
                Card(
                  color: const Color(0xFFFFF4F4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(color: Colors.red.withValues(alpha: 0.3)),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          color: Color(0xFFC62828),
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'The model is unsure about this item. Try retaking closer up, with brighter lighting and a plain background.',
                            style: TextStyle(fontSize: 13, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // Medium-confidence Top-2 switch
              if (tier == ConfidenceTier.medium &&
                  top2 != null &&
                  !_isSaved) ...[
                const SizedBox(height: 12),
                Card(
                  color: const Color(0xFFFFF9EE),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: const Color(0xFFEF6C00).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Likely ${WasteInfo.forCategory(widget.result.category).displayName} — or ${WasteInfo.forCategory(top2.category).displayName}?',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: Text(
                                '${WasteInfo.forCategory(widget.result.category).displayName} '
                                    '${(widget.result.confidence * 100).toStringAsFixed(0)}%',
                              ),
                              selected:
                              _activeCategory == widget.result.category,
                              onSelected: (_) =>
                                  _selectCategory(widget.result.category),
                            ),
                            ChoiceChip(
                              label: Text(
                                '${WasteInfo.forCategory(top2.category).displayName} '
                                    '${(top2.confidence * 100).toStringAsFixed(0)}%',
                              ),
                              selected: _activeCategory == top2.category,
                              onSelected: (_) => _selectCategory(top2.category),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              // Clear plastic vs glass disambiguation guardrail
              if (widget.result.needsGlassPlasticCheck && !_isSaved) ...[
                const SizedBox(height: 12),
                Card(
                  color: const Color(0xFFF0F8FA),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: const Color(0xFF00838F).withValues(alpha: 0.35),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(
                              Icons.lightbulb_outline,
                              size: 18,
                              color: Color(0xFF00838F),
                            ),
                            SizedBox(width: 6),
                            Text(
                              'Quick Check: Glass or Plastic?',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                                color: Color(0xFF006064),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Clear or glossy items look alike in photos. Lightweight/flexible or marked PET/PP → Plastic; heavy/rigid → Glass.',
                          style: TextStyle(fontSize: 13, height: 1.4),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _selectCategory('plastic'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                  backgroundColor: _activeCategory == 'plastic'
                                      ? const Color(0xFF1565C0)
                                      .withValues(alpha: 0.12)
                                      : Colors.white,
                                ),
                                child: const Text("It's Plastic"),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () => _selectCategory('glass'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 42),
                                  backgroundColor: _activeCategory == 'glass'
                                      ? const Color(0xFF00838F)
                                      .withValues(alpha: 0.12)
                                      : Colors.white,
                                ),
                                child: const Text("It's Glass"),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 14),

              // Guidance & Eco Tip
              _InfoCard(
                icon: Icons.delete_outline,
                color: info.color,
                title: 'Disposal Guidance',
                description: info.disposal,
              ),
              const SizedBox(height: 10),
              _InfoCard(
                icon: Icons.eco_outlined,
                color: const Color(0xFF2E7D32),
                title: 'Prep & Eco Tip',
                description: '${info.prepTip}\n${info.ecoTip}',
              ),

              const SizedBox(height: 14),

              // All 6 Class Probabilities
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Model Scores (All 6 Classes)',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final pred in widget.result.predictions) ...[
                        _ProbabilityBar(
                          info: WasteInfo.forCategory(pred.category),
                          score: pred.confidence,
                          highlighted: pred.category == _activeCategory,
                        ),
                        if (pred != widget.result.predictions.last)
                          const SizedBox(height: 9),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 18),

              FilledButton.icon(
                onPressed: (_isSaving || _isSaved) ? null : _saveResult,
                icon: Icon(_isSaved ? Icons.check_circle : Icons.save_outlined),
                label: Text(
                  _isSaving
                      ? 'Saving...'
                      : _isSaved
                      ? 'Saved to History'
                      : 'Save Result',
                ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Scan Another Item'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String description;

  const _InfoCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.4,
                      color: Color(0xFF42564B),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProbabilityBar extends StatelessWidget {
  final WasteInfo info;
  final double score;
  final bool highlighted;

  const _ProbabilityBar({
    required this.info,
    required this.score,
    required this.highlighted,
  });

  @override
  Widget build(BuildContext context) {
    final pct = (score * 100).toStringAsFixed(1);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                info.displayName,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
                  color: highlighted ? info.color : const Color(0xFF4E6257),
                ),
              ),
            ),
            Text(
              '$pct%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: highlighted ? FontWeight.w700 : FontWeight.w500,
                color: highlighted ? info.color : const Color(0xFF4E6257),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: score,
            minHeight: 7,
            backgroundColor: const Color(0xFFE7EFEA),
            valueColor: AlwaysStoppedAnimation<Color>(
              highlighted ? info.color : info.color.withValues(alpha: 0.45),
            ),
          ),
        ),
      ],
    );
  }
}