import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:materialsip/app/app.dart';
import 'package:materialsip/core/app_controller.dart';
import 'package:materialsip/core/sip/demo_sip_engine.dart';
import 'package:materialsip/core/storage/app_database.dart';
import 'package:materialsip/features/common/expressive_widgets.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<(AppDatabase, DemoSipEngine, AppController)> _createHarness(
  WidgetTester tester,
) async {
  late AppDatabase db;
  late DemoSipEngine engine;
  late AppController controller;

  await tester.runAsync(() async {
    db = await AppDatabase.open(customPath: inMemoryDatabasePath);
    engine = DemoSipEngine(
      registrationDelay: const Duration(milliseconds: 5),
      outboundAnswerDelay: const Duration(milliseconds: 15),
    );
    controller = AppController(
      database: db,
      engineFactory: (_) => engine,
      initialWindowsAccent: const Color(0xFFF7630C),
    );
    await controller.init();
    await controller.updateSettings(
      controller.settings.copyWith(localeCode: 'ru'),
    );
    await Future<void>.delayed(const Duration(milliseconds: 15));
  });

  addTearDown(() async {
    controller.dispose();
    await db.close();
  });

  return (db, engine, controller);
}

void main() {
  testWidgets('Compact layout uses NavigationBar and runs full call lifecycle',
      (tester) async {
    tester.view.physicalSize = const Size(410, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final (_, _, controller) = await _createHarness(tester);

    await tester.pumpWidget(MaterialSipApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    // Dial "104" on expressive keypad
    await tester.tap(find.text('1'));
    await tester.tap(find.text('0'));
    await tester.tap(find.text('4'));
    await tester.pump();
    expect(controller.dialInput, '104');

    // Start call -> enters ActiveCallStage
    await tester.tap(find.text('Позвонить'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump();
    await tester.pump();
    expect(find.text('Завершить'), findsOneWidget);
    expect(find.text('104'), findsWidgets);

    // Hang up -> returns to dialer and persists call log into SQLite
    await tester.tap(find.text('Завершить'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    await tester.pumpAndSettle();
    expect(find.text('Завершить'), findsNothing);

    // Switch to Recents tab and verify persisted entry is shown
    await tester.tap(find.text('История'));
    await tester.pumpAndSettle();
    expect(find.text('104'), findsWidgets);
  });

  testWidgets('Medium and Expanded layouts adapt cleanly to NavigationRail + 2 panes',
      (tester) async {
    tester.view.physicalSize = const Size(720, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final (_, engine, controller) = await _createHarness(tester);

    await tester.pumpWidget(MaterialSipApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);

    // Resize to Expanded desktop width
    tester.view.physicalSize = const Size(1160, 780);
    await tester.pumpAndSettle();
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Громкость и звук'), findsOneWidget);

    // Trigger incoming call overlay and verify answer/decline controls
    engine.simulateIncomingCall(number: '208', name: 'Anna Ozoliņa');
    await tester.pump();
    await tester.pump();
    expect(find.text('Anna Ozoliņa'), findsOneWidget);
    expect(find.text('Ответить'), findsOneWidget);
    expect(find.text('Отклонить'), findsOneWidget);

    await tester.tap(find.text('Отклонить'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pumpAndSettle();
    expect(find.text('Ответить'), findsNothing);
  });

  testWidgets('Switches live between Russian, Latvian, and English locales',
      (tester) async {
    tester.view.physicalSize = const Size(1000, 760);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final (_, _, controller) = await _createHarness(tester);

    await tester.pumpWidget(MaterialSipApp(controller: controller));
    await tester.pumpAndSettle();
    expect(find.text('Набор'), findsOneWidget);

    await tester.runAsync(
      () => controller.updateSettings(
        controller.settings.copyWith(localeCode: 'lv'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Tastatūra'), findsOneWidget);

    await tester.runAsync(
      () => controller.updateSettings(
        controller.settings.copyWith(localeCode: 'en'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Keypad'), findsOneWidget);
  });

  testWidgets('AudioLevelBar renders non-zero height and proportional width',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 200,
              child: AudioLevelBar(level: 0.5, color: Colors.green),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final barSize = tester.getSize(
      find.descendant(
        of: find.byType(AnimatedFractionallySizedBox),
        matching: find.byType(ColoredBox),
      ),
    );
    expect(barSize.width, closeTo(100, 1.0));
    expect(barSize.height, equals(8.0));
  });
}
