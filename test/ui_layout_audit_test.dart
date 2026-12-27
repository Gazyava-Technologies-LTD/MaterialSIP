import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:materialsip/app/app.dart';
import 'package:materialsip/core/app_controller.dart';
import 'package:materialsip/core/models/sip_models.dart';
import 'package:materialsip/core/sip/demo_sip_engine.dart';
import 'package:materialsip/core/storage/app_database.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Future<(AppDatabase, AppController)> _buildRichHarness(
  WidgetTester tester, {
  required String localeCode,
}) async {
  late AppDatabase db;
  late AppController controller;

  await tester.runAsync(() async {
    db = await AppDatabase.open(customPath: inMemoryDatabasePath);
    await db.insertCallLog(
      CallLogEntry(
        id: 'log-1',
        callId: 'c1',
        number: '601',
        name: 'Asterisk Echo Test Service',
        direction: CallDirection.outgoing,
        timestamp: DateTime(2026, 12, 27, 15, 0),
        durationSeconds: 42,
        sipInfo: '200 Normal call clearing',
        accountLabel: '2001@pbx.example.invalid:15501',
      ),
    );
    controller = AppController(
      database: db,
      engineFactory: (_) => DemoSipEngine(
        registrationDelay: const Duration(milliseconds: 5),
        outboundAnswerDelay: const Duration(milliseconds: 10),
      ),
      initialWindowsAccent: const Color(0xFF1A73E8),
    );
    await controller.init();
    await controller.saveAccount(
      const SipAccount(
        id: 'acc-long',
        label: '',
        server: 'pbx.example.invalid:15501',
        domain: 'pbx.example.invalid:15501',
        username: '2001',
        password: 'demo-password',
        transport: SipTransport.tls,
        srtp: SrtpMode.mandatory,
        isActive: true,
      ),
    );
    await controller.saveContact(
      const Contact(
        id: 'c-1',
        name: 'Aleksandrs Ozoliņš-Bērziņš',
        number: '+371 2911 4402',
        notes: 'SIP test line',
        isFavorite: true,
      ),
    );
    await controller.updateSettings(
      controller.settings.copyWith(localeCode: localeCode),
    );
    await Future<void>.delayed(const Duration(milliseconds: 15));
  });

  addTearDown(() async {
    controller.dispose();
    await db.close();
  });

  return (db, controller);
}

void _expectSingleLineText(WidgetTester tester, String label) {
  final finder = find.text(label);
  expect(finder, findsWidgets, reason: 'Expected text "$label" to be rendered');
  final size = tester.getSize(finder.first);
  // A single line of button text at normal scale is <= 26px tall; wrapped text is >= 34px.
  expect(
    size.height,
    lessThanOrEqualTo(28.0),
    reason: 'Text "$label" wrapped onto multiple lines (height=${size.height})',
  );
}

void main() {
  for (final locale in ['ru', 'lv', 'en']) {
    testWidgets(
      'Minimum window 340x560 renders all tabs, dialogs, and call states cleanly ($locale)',
      (tester) async {
        tester.view.physicalSize = const Size(340, 560);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final (_, controller) =
            await _buildRichHarness(tester, localeCode: locale);
        final engine = controller.demoEngine!;

        await tester.pumpWidget(MaterialSipApp(controller: controller));
        await tester.pumpAndSettle();

        // 1. Dialer with Redial + Call button visible simultaneously: Call must stay single-line!
        final callLabel = switch (locale) {
          'ru' => 'Позвонить',
          'lv' => 'Zvanīt',
          _ => 'Call',
        };
        _expectSingleLineText(tester, callLabel);

        // 2. Incoming call card on 340x560: Answer & Decline must stay single-line!
        engine.simulateIncomingCall(
          number: '+371 2911 4402',
          name: 'Aleksandrs Ozoliņš',
        );
        await tester.pumpAndSettle();
        final answerLabel = switch (locale) {
          'ru' => 'Ответить',
          'lv' => 'Atbildēt',
          _ => 'Answer',
        };
        final declineLabel = switch (locale) {
          'ru' => 'Отклонить',
          'lv' => 'Noraidīt',
          _ => 'Decline',
        };
        _expectSingleLineText(tester, answerLabel);
        _expectSingleLineText(tester, declineLabel);

        // 3. Answer -> ActiveCallStage with 6 controls + Hangup + Transfer dialog + DTMF
        // Note: use bounded pump() while call is active because DemoSipEngine emits
        // continuous audio meter updates.
        await tester.tap(find.text(answerLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        final hangupLabel = switch (locale) {
          'ru' => 'Завершить',
          'lv' => 'Beigt zvanu',
          _ => 'End call',
        };
        _expectSingleLineText(tester, hangupLabel);

        // Open Transfer dialog on 340x560 (scroll into view first on minimal height)
        final cancelLabel = switch (locale) {
          'ru' => 'Отмена',
          'lv' => 'Atcelt',
          _ => 'Cancel',
        };
        final transferLabel = switch (locale) {
          'ru' => 'Перевести',
          'lv' => 'Pāradresēt',
          _ => 'Transfer',
        };
        await tester.ensureVisible(find.text(transferLabel));
        await tester.pump();
        await tester.tap(find.text(transferLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(find.text(cancelLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.byType(AlertDialog), findsNothing);

        // Open inline DTMF keypad (match toggle button specifically; on lv navDialer also uses "Tastatūra")
        final keypadToggle = find.descendant(
          of: find.byType(GridView),
          matching: find.byIcon(Icons.dialpad_rounded),
        );
        await tester.ensureVisible(keypadToggle.first);
        await tester.pump();
        await tester.tap(keypadToggle.first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // End call
        await tester.tap(find.text(hangupLabel));
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        // 4. Registration error banner on 340x560
        engine.simulateRegistrationError(
          code: 503,
          message: '503 Service Unavailable (TLS handshake timeout)',
        );
        await tester.pumpAndSettle();
        await tester.runAsync(() => engine.restoreOnline());
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 15)),
        );
        await tester.pumpAndSettle();

        // 5. Recents tab + detail bottom sheet
        final navDestinations = find.byType(NavigationDestination);
        await tester.tap(navDestinations.at(1));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ListTile).first);
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.byType(Scaffold).first)).pop();
        await tester.pumpAndSettle();

        // 6. Contacts tab + contact editor dialog
        await tester.tap(navDestinations.at(2));
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.person_add_alt_1_rounded).first);
        await tester.pumpAndSettle();
        await tester.tap(find.text(cancelLabel));
        await tester.pumpAndSettle();

        // 7. Settings tab (scroll through all sections including audio dropdowns & SegmentedButtons)
        await tester.tap(navDestinations.at(3));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pumpAndSettle();

        // 8. Accounts manager sheet + Account editor dialog (with Advanced expanded)
        await tester.tap(find.byIcon(Icons.expand_more_rounded).first);
        await tester.pumpAndSettle();
        await tester.tap(find.byIcon(Icons.add_rounded).first);
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byType(ExpansionTile));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ExpansionTile));
        await tester.pumpAndSettle();
        await tester.tap(find.text(cancelLabel));
        await tester.pumpAndSettle();
      },
    );
  }

  testWidgets('All breakpoints (340, 410, 600, 840, 1200) resize cleanly across all tabs',
      (tester) async {
    final (_, controller) = await _buildRichHarness(tester, localeCode: 'ru');
    addTearDown(tester.view.resetPhysicalSize);

    for (final size in const [
      Size(340, 560),
      Size(410, 740),
      Size(600, 680),
      Size(840, 700),
      Size(1200, 800),
    ]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(MaterialSipApp(controller: controller));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Overflow on Dialer at $size');

      // Visit Recents, Contacts, and Settings at every breakpoint
      for (final icon in [
        Icons.history_rounded,
        Icons.contacts_outlined,
        Icons.settings_outlined,
        Icons.dialpad_rounded,
      ]) {
        final target = find.byIcon(icon);
        if (target.evaluate().isNotEmpty) {
          await tester.tap(target.first);
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow on tab $icon at $size',
          );
        }
      }
    }
  });
}
