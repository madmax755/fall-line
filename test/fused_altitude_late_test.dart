import 'package:flutter_test/flutter_test.dart';

import 'support/baro_day.dart';
import 'support/fused_altitude_score.dart';

void main() {
  test('a day with the barometer: starts after 40 min', () {
    checkBaroScenario(
      'barometer starts after 40 min',
      BaroDay(seed: 7, lateS: 2400),
      fullDay: false,
    );
  });
}
