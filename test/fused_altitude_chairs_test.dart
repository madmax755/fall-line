import 'package:flutter_test/flutter_test.dart';

import 'support/baro_day.dart';
import 'support/fused_altitude_score.dart';

void main() {
  test('a day with the barometer: chairs only (open sky)', () {
    checkBaroScenario(
      'chairs only (open sky)',
      BaroDay(seed: 5, cabins: false),
      fullDay: true,
    );
  });
}
