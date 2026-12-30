import 'package:flutter_test/flutter_test.dart';

import 'support/baro_day.dart';
import 'support/fused_altitude_score.dart';

void main() {
  test('a day with the barometer: lost 6 min near a cabin top', () {
    checkBaroScenario(
      'barometer lost 6 min near a cabin top',
      BaroDay(seed: 8, gapInCabin: true),
      fullDay: false,
    );
  });
}
