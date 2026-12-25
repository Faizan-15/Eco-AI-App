import 'package:ecosortai/services/classification_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  ClassificationResult makeResult(List<ClassScore> scores) {
    return ClassificationResult(
      category: scores.first.category,
      confidence: scores.first.confidence,
      predictions: scores,
      inferenceMs: 42,
    );
  }

  group('ClassificationResult confidence tiers', () {
    test('classifies high, medium, and low bands accurately', () {
      expect(makeResult(const [ClassScore(category: 'paper', confidence: 0.70)]).tier, ConfidenceTier.high);
      expect(makeResult(const [ClassScore(category: 'paper', confidence: 0.69)]).tier, ConfidenceTier.medium);
      expect(makeResult(const [ClassScore(category: 'paper', confidence: 0.50)]).tier, ConfidenceTier.medium);
      expect(makeResult(const [ClassScore(category: 'paper', confidence: 0.49)]).tier, ConfidenceTier.low);
    });
  });

  group('ClassificationResult guardrails & lookup', () {
    test('triggers glass/plastic check when both appear in Top-2', () {
      final r1 = makeResult(const [
        ClassScore(category: 'glass', confidence: 0.75),
        ClassScore(category: 'plastic', confidence: 0.19),
      ]);
      final r2 = makeResult(const [
        ClassScore(category: 'plastic', confidence: 0.60),
        ClassScore(category: 'glass', confidence: 0.25),
      ]);
      expect(r1.needsGlassPlasticCheck, isTrue);
      expect(r2.needsGlassPlasticCheck, isTrue);
    });

    test('triggers check for uncertain glass below 92% but not confident glass or paper', () {
      final uncertainGlass = makeResult(const [
        ClassScore(category: 'glass', confidence: 0.85),
        ClassScore(category: 'metal', confidence: 0.10),
      ]);
      final confidentGlass = makeResult(const [
        ClassScore(category: 'glass', confidence: 0.95),
        ClassScore(category: 'metal', confidence: 0.03),
      ]);
      final paper = makeResult(const [
        ClassScore(category: 'paper', confidence: 0.90),
        ClassScore(category: 'metal', confidence: 0.06),
      ]);

      expect(uncertainGlass.needsGlassPlasticCheck, isTrue);
      expect(confidentGlass.needsGlassPlasticCheck, isFalse);
      expect(paper.needsGlassPlasticCheck, isFalse);
    });

    test('scoreFor and secondBest return expected values', () {
      final r = makeResult(const [
        ClassScore(category: 'paper', confidence: 0.80),
        ClassScore(category: 'other', confidence: 0.12),
      ]);

      expect(r.secondBest?.category, 'other');
      expect(r.scoreFor(' OTHER '), closeTo(0.12, 1e-9));
      expect(r.scoreFor('glass'), 0.0);
    });
  });
}
