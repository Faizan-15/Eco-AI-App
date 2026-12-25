import 'package:ecosortai/utils/waste_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WasteInfo', () {
    test('defines all 6 waste categories with unique keys', () {
      expect(WasteInfo.all.length, 6);
      final keys = WasteInfo.all.map((e) => e.key).toSet();
      expect(
        keys,
        equals({'plastic', 'paper', 'glass', 'metal', 'organic', 'other'}),
      );
    });

    test('resolves categories case-insensitively with trimming', () {
      expect(WasteInfo.forCategory('  PLASTIC ').key, 'plastic');
      expect(WasteInfo.forCategory('Glass').binName, 'Glass Recycling');
    });

    test('falls back to other for unknown labels', () {
      expect(WasteInfo.forCategory('unknown_label').key, 'other');
    });
  });
}
