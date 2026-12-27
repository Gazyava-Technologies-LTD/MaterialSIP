import 'package:flutter_test/flutter_test.dart';
import 'package:materialsip/core/models/sip_models.dart';
import 'package:materialsip/core/sip/pjsip_ffi_engine.dart';

void main() {
  test('PjsipFfiEngine loads materialsip_core.dll and enumerates Windows audio devices', () async {
    if (!PjsipFfiEngine.isNativeLibraryAvailable()) {
      markTestSkipped(
        'materialsip_core.dll not built yet; run scripts/build_native.ps1',
      );
      return;
    }

    final engine = PjsipFfiEngine();
    addTearDown(engine.dispose);

    await engine.initialize(const AppSettings(engineMode: SipEngineMode.pjsip));
    expect(engine.currentSnapshot.engineError, isNull);
    expect(engine.currentSnapshot.audioDevices, isNotEmpty);
  });
}
