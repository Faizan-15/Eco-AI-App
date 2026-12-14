import 'package:material_ui/material_ui.dart';

class WasteInfo {
  final String key;
  final String displayName;
  final String binName;
  final Color color;
  final IconData icon;
  final String disposal;
  final String prepTip;
  final String ecoTip;

  const WasteInfo({
    required this.key,
    required this.displayName,
    required this.binName,
    required this.color,
    required this.icon,
    required this.disposal,
    required this.prepTip,
    required this.ecoTip,
  });

  static const List<WasteInfo> all = [
    WasteInfo(
      key: 'plastic',
      displayName: 'Plastic',
      binName: 'Plastic Recycling',
      color: Color(0xFF1565C0),
      icon: Icons.local_drink,
      disposal:
          'Place clean recyclable plastic bottles, cups, and containers in the plastic recycling bin.',
      prepTip:
          'Empty liquids, give a quick rinse, and flatten bottles. Check for PET (1), HDPE (2), or PP (5) marks.',
      ecoTip:
          'Rinsing out residue prevents food waste from contaminating an entire recycling batch.',
    ),
    WasteInfo(
      key: 'paper',
      displayName: 'Paper',
      binName: 'Paper Recycling',
      color: Color(0xFFEF6C00),
      icon: Icons.description,
      disposal:
          'Place clean paper, registers, newspapers, and cardboard in the paper recycling bin.',
      prepTip:
          'Keep dry and flat. Remove heavy plastic covers or greasy food-stained sections before recycling.',
      ecoTip:
          'Recycling clean paper saves water and energy while lowering landfill methane emissions.',
    ),
    WasteInfo(
      key: 'glass',
      displayName: 'Glass',
      binName: 'Glass Recycling',
      color: Color(0xFF00838F),
      icon: Icons.local_bar,
      disposal:
          'Keep glass bottles and jars separate for glass recycling. Wrap broken pieces carefully for safe handling.',
      prepTip:
          'Empty and rinse containers. Remove metal lids and sort them separately when possible.',
      ecoTip:
          'Glass can be recycled repeatedly without losing purity or structural quality.',
    ),
    WasteInfo(
      key: 'metal',
      displayName: 'Metal',
      binName: 'Metal Recycling',
      color: Color(0xFF455A64),
      icon: Icons.hardware,
      disposal:
          'Recycle clean beverage cans, tin cans, and foil where curbside metal recycling is accepted.',
      prepTip:
          'Empty food or drink residue and watch for sharp edges. Small chrome tools or mixed hardware may belong in general waste.',
      ecoTip:
          'Recycling aluminum cans uses only a small fraction of the energy needed to make new cans.',
    ),
    WasteInfo(
      key: 'organic',
      displayName: 'Organic',
      binName: 'Organic / Compost',
      color: Color(0xFF2E7D32),
      icon: Icons.compost,
      disposal:
          'Separate fruit peels, vegetable scraps, and garden trimmings for composting or green-waste collection.',
      prepTip:
          'Keep plastic stickers, twist ties, and wrappers out of compostable waste.',
      ecoTip:
          'Composting diverts wet waste from landfills and turns it into nutrient-rich soil.',
    ),
    WasteInfo(
      key: 'other',
      displayName: 'Other',
      binName: 'General / Special Waste',
      color: Color(0xFF6A1B9A),
      icon: Icons.delete_outline,
      disposal:
          'Place non-recyclable or mixed-material items in general waste. Drop batteries, electronics, and sharp tools at proper collection points.',
      prepTip:
          'Do not put multi-layer wrappers, heavily soiled items, or unknown mixed materials into recycling bins.',
      ecoTip:
          'Keeping non-recyclables out of recycling bins reduces sorting errors and keeps clean recyclables usable.',
    ),
  ];

  static final Map<String, WasteInfo> _byKey = {
    for (final item in all) item.key: item,
  };

  static WasteInfo forCategory(String rawCategory) {
    return _byKey[rawCategory.trim().toLowerCase()] ?? _byKey['other']!;
  }
}
