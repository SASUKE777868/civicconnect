import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/services/civic_ml_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CivicMlEngine v4.0.0 Exact Trained ML Inference Verification', () {
    setUpAll(() async {
      await CivicMlEngine.instance.loadModel();
    });

    test('loads v4.0.0 trained ML metrics from assets', () {
      expect(CivicMlEngine.instance.isLoaded, isTrue);
      final metrics = CivicMlEngine.instance.getBenchmarkMetrics();
      final lr = metrics['logisticRegression'] as Map<String, dynamic>;
      final xgb = metrics['xgboost'] as Map<String, dynamic>;
      expect((lr['accuracy'] as num).toDouble(), greaterThan(0.98));
      expect((xgb['accuracy'] as num).toDouble(), greaterThan(0.98));
    });

    test('classifies real-world & tricky overlapping civic complaints accurately', () {
      final cases = <String, ComplaintCategory>{
        // Core 7 categories
        'Big pothole near bus stand causing bike riders to fall daily':
            ComplaintCategory.roadPothole,
        'Garbage not collected for three days dustbin overflowing with kachra':
            ComplaintCategory.garbage,
        'No drinking water supply in taps since morning water pipe leaking':
            ComplaintCategory.waterSupply,
        'Drainage overflowing onto road with blocked nala and open manhole':
            ComplaintCategory.drainage,
        'Street light not working for a week live sparking wire on electric pole':
            ComplaintCategory.streetLight,
        'Traffic signal not working at main junction causing severe traffic jam':
            ComplaintCategory.traffic,
        'Stray dogs chasing kids near public park gate and loudspeaker noise':
            ComplaintCategory.other,
        // Tricky overlapping disambiguation cases
        'Traffic signal light broken on main road causing accident':
            ComplaintCategory.traffic,
        'Drinking water pipe burst flooding the main road':
            ComplaintCategory.waterSupply,
        'Street lamp pole broken on main road pitch dark at night':
            ComplaintCategory.streetLight,
        'Sewage drain choked and waterlogged street after rain':
            ComplaintCategory.drainage,
      };

      for (final entry in cases.entries) {
        final pred = CivicMlEngine.instance.predict(entry.key);
        expect(
          pred.category,
          entry.value,
          reason: 'Expected ${entry.value} for "${entry.key}", got ${pred.category}',
        );
        expect(pred.modelUsed, contains('CivicML v6.0.0'));
        expect(pred.modelUsed, contains('Trained TF-IDF + Logistic Regression'));
      }
    });

    test('flags safety hazards as urgent', () {
      final pred = CivicMlEngine.instance.predict(
        'Open manhole near school gate with live wire sparking after rain',
      );
      expect(pred.isUrgent, isTrue);
      expect(pred.urgencyReason, contains('ML Safety Hazard Detected'));
    });
  });
}
