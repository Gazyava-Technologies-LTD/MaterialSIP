import 'package:flutter_test/flutter_test.dart';
import 'package:materialsip/core/models/sip_models.dart';
import 'package:materialsip/core/sip/pjsip_ffi_engine.dart';

void main() {
  test('PjsipFfiEngine resolves Windows and Linux native library candidates', () {
    final winPaths = PjsipFfiEngine.candidateLibraryPaths(
      isWindowsOverride: true,
      executablePath: r'C:\App\materialsip.exe',
      currentDir: r'D:\repo',
    );
    expect(winPaths.first, endsWith('materialsip_core.dll'));
    expect(
      winPaths.any((p) => p.contains('windows-x64') && p.endsWith('materialsip_core.dll')),
      isTrue,
    );

    final linuxPaths = PjsipFfiEngine.candidateLibraryPaths(
      isWindowsOverride: false,
      executablePath: '/usr/lib/materialsip/materialsip',
      currentDir: '/home/dev/MaterialSIP',
    );
    expect(linuxPaths.first, endsWith('libmaterialsip_core.so'));
    expect(linuxPaths.any((p) => p.contains('linux-x64')), isTrue);
    expect(linuxPaths.any((p) => p.contains('linux-arm64')), isTrue);
    expect(linuxPaths, contains('/usr/lib/materialsip/lib/libmaterialsip_core.so'));
    expect(linuxPaths, contains('libmaterialsip_core.so'));

    final androidPaths = PjsipFfiEngine.candidateLibraryPaths(
      isWindowsOverride: false,
      isAndroidOverride: true,
    );
    expect(androidPaths, equals(const ['libmaterialsip_core.so']));
  });

  test('PjsipFfiEngine loads native core library and enumerates audio devices', () async {
    if (!PjsipFfiEngine.isNativeLibraryAvailable()) {
      markTestSkipped(
        '${PjsipFfiEngine.libraryFileName} not built yet; run scripts/build_native.ps1 or scripts/build_native_linux.sh',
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
