import 'dart:io';

import 'package:ecosortai/services/classification_service.dart';
import 'package:ecosortai/utils/waste_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('labels.txt matches expected count, order, and WasteInfo keys', () {
    final file = File('assets/models/labels.txt');
    expect(file.existsSync(), isTrue);

    final labels = file
        .readAsLinesSync()
        .map((line) => line.trim().toLowerCase())
        .where((line) => line.isNotEmpty)
        .toList();

    expect(labels.length, ClassificationService.expectedClasses);
    expect(
      labels,
      equals(['glass', 'metal', 'organic', 'paper', 'plastic', 'other']),
    );
    for (final label in labels) {
      expect(WasteInfo.forCategory(label).key, label);
    }
  });
}
