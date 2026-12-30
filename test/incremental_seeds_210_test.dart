import 'package:flutter_test/flutter_test.dart';
import 'package:skitracker/core/incremental_analyzer.dart';
import 'package:skitracker/core/motion_classifier.dart';

import 'support/incremental_match.dart';
import 'support/synthetic_day.dart';

void main() {
  const classifier = MotionClassifier();

  test('final stats are exact for seeds 210-214 and update cadences', () {
    for (int seed = 210; seed < 215; seed++) {
      final pts = SyntheticDayGenerator.fullDay(seed: seed).points;
      final full = classifier.analyze(pts);
      for (final step in [1, 5, 61, 900]) {
        final inc = IncrementalAnalyzer();
        for (int i = 0; i < pts.length; i++) {
          inc.add(pts[i]);
          if (i % step == 0) inc.update();
        }
        expectSameAnalysis(inc.update(), full, reason: 'seed $seed step $step');
      }
    }
  });
}
