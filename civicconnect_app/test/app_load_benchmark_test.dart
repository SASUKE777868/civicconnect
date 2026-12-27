import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:civicconnect_app/models/complaint.dart';
import 'package:civicconnect_app/models/complaint_category.dart';
import 'package:civicconnect_app/screens/auth/welcome_auth_screen.dart';
import 'package:civicconnect_app/services/civic_ai.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('1. App UI First-Frame Render Load Benchmark', (WidgetTester tester) async {
    final uiSw = Stopwatch()..start();
    await tester.pumpWidget(const MaterialApp(home: WelcomeAuthScreen()));
    await tester.pump();
    uiSw.stop();
    // Dispose WelcomeAuthScreen cleanly to cancel its 4s carousel timer
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();

    // ignore: avoid_print
    print('APP_LOAD_UI_FIRST_FRAME_MS=${uiSw.elapsedMilliseconds}');
  });

  test('2. CivicAI v5.0 Model Load, 500x Classification & 500x Duplicate Stress Benchmark', () async {
    final loadSw = Stopwatch()..start();
    await CivicAI.instance.ensureReady();
    loadSw.stop();

    const samples = [
      'Deep pothole near main junction causing severe traffic jam and accident risk',
      'Garbage bin overflowing for 4 days with foul smell near school gate',
      'Drinking water pipeline burst flooding the entire residential street',
      'Blocked stormwater drain and sewage overflow on market road',
      'Street lights not working near park making area completely dark at night',
    ];
    final mlSw = Stopwatch()..start();
    for (int i = 0; i < 500; i++) {
      final res = await CivicAI.instance.analyze(description: samples[i % samples.length]);
      expect(res.confidencePercent, greaterThan(0));
    }
    mlSw.stop();

    final activePool = List<Complaint>.generate(
      50,
      (i) => Complaint(
        id: 'CC-2026-${i.toString().padLeft(5, '0')}',
        citizenUid: 'u$i',
        category: ComplaintCategory.roadPothole,
        title: 'Road pothole at junction $i',
        description: 'Large pothole near main road junction $i',
        latitude: 16.5065 + (i * 0.0005),
        longitude: 80.6485 + (i * 0.0005),
        status: ComplaintStatus.submitted,
      ),
    );
    final dupSw = Stopwatch()..start();
    int dupHits = 0;
    for (int i = 0; i < 500; i++) {
      final match = CivicAI.instance.detectDuplicate(
        description: 'Large pothole near main road junction 0',
        category: ComplaintCategory.roadPothole,
        existing: activePool,
        latitude: 16.5066,
        longitude: 80.6486,
      );
      if (match != null) dupHits++;
    }
    dupSw.stop();
    expect(dupHits, equals(500));

    final mlAvgMs = mlSw.elapsedMicroseconds / 500.0 / 1000.0;
    final dupAvgMs = dupSw.elapsedMicroseconds / 500.0 / 1000.0;

    // ignore: avoid_print
    print('APP_LOAD_AI_MODEL_INIT_MS=${loadSw.elapsedMilliseconds}');
    // ignore: avoid_print
    print('APP_LOAD_500_ML_TOTAL_MS=${mlSw.elapsedMilliseconds} (avg=${mlAvgMs.toStringAsFixed(3)} ms/op)');
    // ignore: avoid_print
    print('APP_LOAD_500_DUP_TOTAL_MS=${dupSw.elapsedMilliseconds} (avg=${dupAvgMs.toStringAsFixed(3)} ms/op)');
  });
}
