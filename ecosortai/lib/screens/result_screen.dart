import 'dart:io';

import 'package:flutter/material.dart';

import '../services/history_service.dart';

class ResultScreen extends StatefulWidget {
  final File imageFile;
  final String category;
  final double confidence;

  const ResultScreen({
    super.key,
    required this.imageFile,
    required this.category,
    required this.confidence,
  });

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  bool _isSaving = false;
  bool _isSaved = false;

  Future<void> _saveResult() async {
    if (_isSaving || _isSaved) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await HistoryService.instance.saveScan(
        imageFile: widget.imageFile,
        category: widget.category,
        confidence: widget.confidence,
      );

      if (!mounted) return;

      setState(() {
        _isSaved = true;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Result saved successfully!'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save result: $e'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  String get _guidance {
    switch (widget.category.toLowerCase()) {
      case 'plastic':
        return 'Empty and clean recyclable plastic items. '
            'Follow local recycling instructions.';

      case 'paper':
        return 'Keep clean paper and cardboard dry. '
            'Separate heavily contaminated materials.';

      case 'glass':
        return 'Keep glass separate and handle broken '
            'glass carefully.';

      case 'metal':
        return 'Empty metal containers and separate '
            'them for recycling where accepted.';

      case 'organic':
        return 'Separate suitable food and plant waste '
            'for composting where facilities exist.';

      default:
        return 'Check local waste disposal guidelines.';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F8F4),
      appBar: AppBar(
        title: const Text('Classification Result'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Image.file(
                widget.imageFile,
                height: 240,
                fit: BoxFit.cover,
              ),
            ),

            const SizedBox(height: 20),

            Card(
              color: Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    const Icon(
                      Icons.recycling,
                      size: 55,
                      color: Colors.green,
                    ),

                    const SizedBox(height: 10),

                    Text(
                      widget.category.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Confidence: '
                          '${(widget.confidence * 100).toStringAsFixed(1)}%',
                      style: const TextStyle(fontSize: 17),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 15),

            _ResultCard(
              icon: Icons.delete_outline,
              title: 'Disposal Guidance',
              description: _guidance,
            ),

            const SizedBox(height: 12),

            const _ResultCard(
              icon: Icons.eco_outlined,
              title: 'Environmental Tip',
              description:
              'Proper waste separation supports recycling '
                  'and reduces contamination.',
            ),

            const SizedBox(height: 20),

            ElevatedButton.icon(
              onPressed: _isSaving || _isSaved
                  ? null
                  : _saveResult,
              icon: Icon(
                _isSaved
                    ? Icons.check_circle
                    : Icons.save_outlined,
              ),
              label: Text(
                _isSaving
                    ? 'Saving...'
                    : _isSaved
                    ? 'Saved Successfully'
                    : 'Save Result',
              ),
            ),

            const SizedBox(height: 10),

            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(context);
              },
              icon: const Icon(Icons.camera_alt_outlined),
              label: const Text('Scan Another Item'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;

  const _ResultCard({
    required this.icon,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.green, size: 30),

            const SizedBox(width: 14),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(description),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}