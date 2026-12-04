import 'package:flutter_test/flutter_test.dart';
import 'package:odot/src/api/api_client.dart';
import 'package:odot/src/api/api_exception.dart';
import 'package:odot/src/appearance_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('appearance preferences load and persist typed values', () async {
    SharedPreferences.setMockInitialValues({
      'ui.theme': 'light',
      'ui.text_scale': 1.2,
      'ui.week_stats': true,
    });
    final controller = AppearanceController();
    await controller.load(await SharedPreferences.getInstance());
    expect(controller.themeMode, isNotNull);
    expect(controller.textScale, 1.2);
    expect(controller.showWeekStats, isTrue);
    await controller.setTextScale(1.3);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('ui.text_scale'), 1.3);
  });

  test('NoServerClient refuses every transport call', () async {
    final client = NoServerClient();
    await expectLater(
      client.send('GET', '/api/v1/health'),
      throwsA(isA<ApiException>().having((e) => e.code, 'code', 'local_only')),
    );
  });
}
