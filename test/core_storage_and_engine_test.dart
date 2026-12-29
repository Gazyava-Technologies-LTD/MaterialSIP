import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:materialsip/core/app_controller.dart';
import 'package:materialsip/core/models/sip_models.dart';
import 'package:materialsip/core/sip/demo_sip_engine.dart';
import 'package:materialsip/core/sip/pjsip_ffi_engine.dart';
import 'package:materialsip/core/storage/app_database.dart';
import 'package:materialsip/core/storage/windows_dpapi.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  group('WindowsDpapiCipher', () {
    test('round-trips SIP password securely on Windows', () {
      const secret = 'S3cur3!Sip#Pass_2026';
      final protected = WindowsDpapiCipher.protect(secret);
      if (Platform.isWindows) {
        expect(protected, startsWith('dpapi:'));
        expect(protected, isNot(contains(secret)));
      }
      expect(WindowsDpapiCipher.unprotect(protected), secret);
    });

    test('handles empty strings safely', () {
      expect(WindowsDpapiCipher.protect(''), '');
      expect(WindowsDpapiCipher.unprotect(''), '');
    });
  });

  group('AppDatabase', () {
    late AppDatabase db;

    setUp(() async {
      db = await AppDatabase.open(customPath: inMemoryDatabasePath);
    });

    tearDown(() async {
      await db.close();
    });

    test('persists accounts with single-active invariant and encrypted password', () async {
      const acc1 = SipAccount(
        id: 'acc-1',
        label: 'Office PBX',
        server: 'pbx.example.com',
        domain: 'pbx.example.com',
        username: '101',
        password: 'demo-password-1',
        transport: SipTransport.tls,
        srtp: SrtpMode.mandatory,
        ice: true,
        isActive: true,
      );
      const acc2 = SipAccount(
        id: 'acc-2',
        label: 'Home SIP',
        server: 'sip.example.org',
        domain: 'sip.example.org',
        username: '202',
        password: 'demo-password-2',
        isActive: true,
      );

      await db.upsertAccount(acc1);
      await db.upsertAccount(acc2);

      final loaded = await db.loadAccounts();
      expect(loaded, hasLength(2));
      expect(loaded.where((a) => a.isActive).map((a) => a.id), ['acc-2']);
      expect(
        loaded.firstWhere((a) => a.id == 'acc-1').password,
        'demo-password-1',
      );
      expect(
        loaded.firstWhere((a) => a.id == 'acc-1').srtp,
        SrtpMode.mandatory,
      );
    });

    test('persists contacts, call logs, and settings', () async {
      await db.upsertContact(
        const Contact(
          id: 'c-1',
          name: 'Anna Ozoliņa',
          number: '104',
          isFavorite: true,
        ),
      );
      await db.insertCallLog(
        CallLogEntry(
          id: 'log-1',
          callId: 'call-1',
          number: '104',
          name: 'Anna Ozoliņa',
          direction: CallDirection.incoming,
          timestamp: DateTime(2026, 12, 27, 15, 0),
          durationSeconds: 75,
          sipInfo: '200 OK',
          accountLabel: 'Office PBX',
        ),
      );
      await db.saveSettings(
        const AppSettings(
          localeCode: 'lv',
          speakerVolume: 0.7,
          recordingFormat: RecordingFormat.mp3,
        ),
      );

      expect((await db.loadContacts()).single.name, 'Anna Ozoliņa');
      expect((await db.loadCallLogs()).single.durationSeconds, 75);
      final settings = await db.loadSettings();
      expect(settings.localeCode, 'lv');
      expect(settings.speakerVolume, closeTo(0.7, 0.001));
      expect(settings.recordingFormat, RecordingFormat.mp3);
    });
  });

  group('DemoSipEngine & AppController telephony flows', () {
    late AppDatabase db;
    late DemoSipEngine engine;
    late AppController controller;

    setUp(() async {
      db = await AppDatabase.open(customPath: inMemoryDatabasePath);
      engine = DemoSipEngine(
        registrationDelay: const Duration(milliseconds: 20),
        outboundAnswerDelay: const Duration(milliseconds: 40),
      );
      controller = AppController(
        database: db,
        engineFactory: (_) => engine,
      );
      await controller.init();
      await Future<void>.delayed(const Duration(milliseconds: 40));
    });

    tearDown(() async {
      controller.dispose();
      await db.close();
    });

    test('registers, handles 2 lines, hold, conference, recording, and transfer', () async {
      expect(
        controller.snapshot.registrationStatus,
        RegistrationStatus.registered,
      );

      // Outbound call 1
      final call1 = await controller.dial('104', displayName: 'Anna');
      expect(call1, isNotNull);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(controller.snapshot.liveCalls, hasLength(1));
      expect(controller.snapshot.liveCalls.first.state, CallState.active);

      // Start & stop recording (WAV file written cleanly)
      final recPath = await controller.toggleRecording(call1!);
      expect(recPath, isNotNull);
      expect(controller.snapshot.liveCalls.first.isRecording, isTrue);
      final stoppedPath = await controller.toggleRecording(call1);
      expect(stoppedPath, recPath);
      expect(controller.snapshot.liveCalls.first.isRecording, isFalse);
      if (recPath != null && File(recPath).existsSync()) {
        File(recPath).deleteSync();
      }

      // Incoming call 2 -> answer auto-holds call 1
      final call2 = engine.simulateIncomingCall(number: '208', name: 'Alex');
      await Future<void>.delayed(Duration.zero);
      expect(controller.snapshot.incomingCall?.callId, call2);
      await controller.answerCall(call2);
      expect(
        controller.snapshot.calls.firstWhere((c) => c.callId == call1).isHeld,
        isTrue,
      );
      expect(
        controller.snapshot.calls.firstWhere((c) => c.callId == call2).state,
        CallState.active,
      );

      // Merge into conference & split
      await controller.mergeConference();
      expect(controller.snapshot.hasConference, isTrue);
      expect(controller.snapshot.conferenceCalls, hasLength(2));

      await controller.splitFromConference(call2);
      expect(controller.snapshot.hasConference, isFalse);

      // Attended transfer finishes both lines and records call logs
      await controller.attendedTransfer(call1, call2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.snapshot.liveCalls, isEmpty);
      expect(controller.callLogs.length, greaterThanOrEqualTo(2));
    });

    test('handles blind transfer and registration error recovery', () async {
      engine.simulateRegistrationError(code: 403, message: '403 Forbidden');
      await Future<void>.delayed(Duration.zero);
      expect(controller.snapshot.registrationStatus, RegistrationStatus.error);
      expect(controller.snapshot.registrationCode, 403);

      await controller.retryRegistration();
      await Future<void>.delayed(const Duration(milliseconds: 40));
      expect(
        controller.snapshot.registrationStatus,
        RegistrationStatus.registered,
      );

      final callId = await controller.dial('301');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await controller.blindTransfer(callId!, '405');
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.snapshot.liveCalls, isEmpty);
      expect(controller.callLogs.first.sipInfo, contains('405'));
    });
    test('plays hangup tone on completed calls but not on missed calls', () async {
      var hangupBeeps = 0;
      controller.onPlayHangupTone = () => hangupBeeps++;

      // Declined incoming call -> missed, no hangup beep
      final incomingId = engine.simulateIncomingCall(number: '111', name: 'Test');
      await Future<void>.delayed(Duration.zero);
      await controller.declineCall(incomingId);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(hangupBeeps, 0);

      // Connected outgoing call -> hangup plays beep once
      final outId = await controller.dial('601');
      await Future<void>.delayed(const Duration(milliseconds: 60));
      await controller.hangupCall(outId!);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(hangupBeeps, 1);
    });

    test('triggers audio permission and call audio mode hooks on call lifecycle', () async {
      var permChecks = 0;
      final audioModes = <(bool, bool)>[];
      controller.onEnsureAudioPermission = () async {
        permChecks++;
        return true;
      };
      controller.onCallAudioModeChanged = (inCall, speakerphone) {
        audioModes.add((inCall, speakerphone));
      };

      final callId = await controller.dial('601');
      expect(permChecks, 1);
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(audioModes, contains((true, false)));

      controller.toggleSpeakerphone();
      expect(controller.speakerphoneEnabled, isTrue);
      expect(audioModes.last, (true, true));

      await controller.hangupCall(callId!);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(controller.speakerphoneEnabled, isFalse);
      expect(audioModes.last, (false, false));
    });
  });

  group('PjsipFfiEngine guards', () {
    test('does not get stuck in registering when uninitialized', () async {
      final pjsip = PjsipFfiEngine();
      const account = SipAccount(
        id: 'acc-test',
        label: 'Test',
        server: '127.0.0.1:5061',
        domain: '127.0.0.1:5061',
        username: '100',
        password: 'secret',
        transport: SipTransport.tls,
      );
      await pjsip.registerAccount(account);
      expect(pjsip.currentSnapshot.registrationStatus, RegistrationStatus.error);
      expect(pjsip.currentSnapshot.engineError, isNotNull);
      await pjsip.dispose();
    });
  });
}
