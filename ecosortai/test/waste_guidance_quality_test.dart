import 'package:ecosortai/utils/waste_info.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('WasteInfo guidance quality', () {
    test('every category has non-empty disposal, prep, and eco guidance', () {
      for (final info in WasteInfo.all) {
        expect(info.displayName.trim(), isNotEmpty);
        expect(info.binName.trim(), isNotEmpty);
        expect(info.disposal.trim().length, greaterThan(20));
        expect(info.prepTip.trim().length, greaterThan(20));
        expect(info.ecoTip.trim().length, greaterThan(20));
      }
    });

    test('every category uses a distinct color and icon', () {
      final colors = WasteInfo.all.map((e) => e.color).toSet();
      final icons = WasteInfo.all.map((e) => e.icon).toSet();
      expect(colors.length, WasteInfo.all.length);
      expect(icons.length, WasteInfo.all.length);
    });
  });
}
