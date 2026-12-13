import 'dart:io';

import 'package:flutter/material.dart';

import '../services/history_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<Map<String, Object?>>> _history;

  @override
  void initState() {
    super.initState();
    _refreshHistory();
  }

  void _refreshHistory() {
    setState(() {
      _history = HistoryService.instance.getScans();
    });
  }

  Future<void> _deleteRecord(
      int id,
      String imagePath,
      ) async {
    try {
      await HistoryService.instance.deleteScan(
        id,
        imagePath,
      );

      if (!mounted) return;

      _refreshHistory();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Record deleted'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delete failed: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh history',
            onPressed: _refreshHistory,
          ),
        ],
      ),

      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _history,
        builder: (context, snapshot) {
          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Unable to load history: ${snapshot.error}',
              ),
            );
          }

          final scans = snapshot.data ?? [];

          if (scans.isEmpty) {
            return const Center(
              child: Text(
                'No scans saved yet.',
                style: TextStyle(fontSize: 17),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: scans.length,
            itemBuilder: (context, index) {
              final scan = scans[index];

              final id = scan['id'] as int;
              final imagePath = scan['image_path'] as String;
              final category = scan['category'] as String;
              final confidence =
              (scan['confidence'] as num).toDouble();
              final date = DateTime.parse(
                scan['scanned_at'] as String,
              ).toLocal();

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.file(
                      File(imagePath),
                      width: 60,
                      height: 60,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                      const Icon(Icons.broken_image),
                    ),
                  ),

                  title: Text(
                    category.toUpperCase(),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  subtitle: Text(
                    'Confidence: '
                        '${(confidence * 100).toStringAsFixed(1)}%\n'
                        '${date.day}/${date.month}/${date.year} '
                        '${date.hour.toString().padLeft(2, '0')}:'
                        '${date.minute.toString().padLeft(2, '0')}',
                  ),

                  isThreeLine: true,

                  trailing: IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                    ),
                    onPressed: () =>
                        _deleteRecord(id, imagePath),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}