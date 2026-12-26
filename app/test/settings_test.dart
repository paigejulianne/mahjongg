import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mahjongg/settings.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('starts empty', () async {
    final settings = await Settings.load();
    expect(settings.getString('layout'), isNull);
    expect(settings.getInt('best_Turtle'), isNull);
    expect(settings.getBool('dimBlocked'), isNull);
  });

  test('saved values are there the next time the game loads', () async {
    final settings = await Settings.load();
    await settings.set('layout', 'Turtle');
    await settings.set('best_Turtle', 125);
    await settings.set('dimBlocked', true);

    final reloaded = await Settings.load();
    expect(reloaded.getString('layout'), 'Turtle');
    expect(reloaded.getInt('best_Turtle'), 125);
    expect(reloaded.getBool('dimBlocked'), isTrue);
  });

  test('a stored value of the wrong type is ignored', () async {
    SharedPreferences.setMockInitialValues({'best_Turtle': 'soon'});
    final settings = await Settings.load();
    expect(settings.getInt('best_Turtle'), isNull);
  });
}
