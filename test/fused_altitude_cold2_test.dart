import 'package:flutter_test/flutter_test.dart';

import 'support/baro_day.dart';
import 'support/fused_altitude_score.dart';

void main() {
  test('a day with the barometer: cold -12 K, drift -3 hPa, seed 2', () {
    checkBaroScenario(
      'cold -12 K, drift -3 hPa, seed 2',
      BaroDay(seed: 2),
      fullDay: true,
    );
  });
}
