import 'package:flutter_test/flutter_test.dart';

import 'support/baro_day.dart';
import 'support/fused_altitude_score.dart';

void main() {
  test('a day with the barometer: mild +5 K, drift +4 hPa', () {
    checkBaroScenario(
      'mild +5 K, drift +4 hPa',
      BaroDay(seed: 3, tempOffsetK: 5, driftHpa: 4),
      fullDay: true,
    );
  });
}
