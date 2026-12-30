import 'package:flutter_test/flutter_test.dart';

import 'support/baro_day.dart';
import 'support/fused_altitude_score.dart';

void main() {
  test('a day with the barometer: standard air, no drift', () {
    checkBaroScenario(
      'standard air, no drift',
      BaroDay(seed: 4, tempOffsetK: 0, driftHpa: 0),
      fullDay: true,
    );
  });
}
