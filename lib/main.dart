import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'core/app_controller.dart';
import 'core/desktop/windows_desktop_service.dart';
import 'core/storage/app_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep decoded image cache tight (MaterialSIP has minimal raster assets).
  PaintingBinding.instance.imageCache
    ..maximumSize = 32
    ..maximumSizeBytes = 12 * 1024 * 1024;

  final database = await AppDatabase.open();
  final controller = AppController(database: database);
  final desktopService = WindowsDesktopService(controller: controller);

  controller.onSnapshotUpdated = (snapshot) {
    desktopService.syncSnapshot(snapshot);
  };
  controller.onPlayDtmfTone = (digit) {
    desktopService.playDtmfTone(digit);
  };
  controller.onPlayHangupTone = () {
    desktopService.playHangupTone();
  };
  controller.onEnsureAudioPermission = () {
    return desktopService.ensureAudioPermission();
  };
  controller.onCallAudioModeChanged = (inCall, speakerphone) {
    desktopService.setCallAudioMode(
      inCall: inCall,
      speakerphone: speakerphone,
    );
  };

  await controller.init();
  await desktopService.attach();
  await desktopService.syncSnapshot(controller.snapshot);

  runApp(
    MaterialSipApp(
      controller: controller,
      desktopService: desktopService,
    ),
  );
}
