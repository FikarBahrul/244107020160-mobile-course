import 'package:flutter_test/flutter_test.dart';
import 'package:week14_deployment_monitoring/core/telemetry.dart';

void main() {
  setUp(Telemetry.resetForTest);

  test('event tetap tercatat saat Firebase tidak aktif', () async {
    await Telemetry.logEvent('beta_app_opened', {'screen_name': 'home'});

    expect(Telemetry.firebaseReady, isFalse);
    expect(Telemetry.events, hasLength(1));
    expect(Telemetry.events.single, contains('beta_app_opened'));
  });

  test('non-fatal tidak dikirim saat Firebase tidak aktif', () async {
    await Telemetry.recordNonFatal(StateError('uji'), StackTrace.current);

    expect(Telemetry.firebaseReady, isFalse);
  });
}
