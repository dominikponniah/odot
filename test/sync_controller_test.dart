import 'package:flutter_test/flutter_test.dart';
import 'package:odot/src/sync_controller.dart';

void main() {
  test('sync interval can be changed within the supported range', () {
    final controller = SyncController(
      sync: () async {},
      canPoll: () => false,
      failed: () => false,
    );
    expect(controller.intervalSeconds, 30);
    controller.setIntervalSeconds(900);
    expect(controller.intervalSeconds, 900);
    controller.setIntervalSeconds(5);
    expect(controller.intervalSeconds, 15);
    controller.stop();
  });
}
