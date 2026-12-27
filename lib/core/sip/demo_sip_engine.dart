import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:path/path.dart' as p;

import '../models/sip_models.dart';
import 'sip_engine.dart';

/// Full-featured SIP state-machine simulator sharing the exact [SipEngine]
/// contract as [PjsipFfiEngine] for offline UX verification and automated tests.
class DemoSipEngine implements SipEngine {
  DemoSipEngine({
    this.registrationDelay = const Duration(milliseconds: 280),
    this.outboundAnswerDelay = const Duration(milliseconds: 900),
  });

  final Duration registrationDelay;
  final Duration outboundAnswerDelay;

  final _snapshotController = StreamController<SipSnapshot>.broadcast();
  final _completedCallController = StreamController<CallLogEntry>.broadcast();
  final _pendingTimers = <Timer>[];
  final _random = Random();

  Timer? _audioMeterTimer;
  int _nextCallSeq = 1;
  int _sampleCallerIdx = 0;
  bool _disposed = false;
  AppSettings _settings = const AppSettings();

  static const _sampleCallers = [
    ('Anna Ozoliņa', '104'),
    ('Алексей Смирнов', '208'),
    ('Jānis Bērziņš', '+371 2911 4402'),
    ('Support Desk', '301'),
  ];

  static List<AudioDevice> _buildDemoAudioDevices() {
    if (Platform.isWindows) {
      return const [
        AudioDevice(
          id: 'default',
          name: 'Windows Default Audio',
          isInput: true,
          isOutput: true,
          isDefault: true,
        ),
        AudioDevice(
          id: 'mic_usb',
          name: 'Studio USB Microphone',
          isInput: true,
          isOutput: false,
        ),
        AudioDevice(
          id: 'headset_bt',
          name: 'Hands-Free Headset (WASAPI)',
          isInput: true,
          isOutput: true,
        ),
        AudioDevice(
          id: 'spk_desk',
          name: 'Desktop Monitor Speakers',
          isInput: false,
          isOutput: true,
        ),
      ];
    }
    if (Platform.isAndroid || Platform.isIOS) {
      return const [
        AudioDevice(
          id: 'default',
          name: 'System Default Audio',
          isInput: true,
          isOutput: true,
          isDefault: true,
        ),
        AudioDevice(
          id: 'earpiece',
          name: 'Phone Earpiece / Speaker',
          isInput: true,
          isOutput: true,
        ),
        AudioDevice(
          id: 'headset_bt',
          name: 'Bluetooth Headset',
          isInput: true,
          isOutput: true,
        ),
      ];
    }
    return const [
      AudioDevice(
        id: 'default',
        name: 'System Default Audio',
        isInput: true,
        isOutput: true,
        isDefault: true,
      ),
      AudioDevice(
        id: 'mic_usb',
        name: 'Studio USB Microphone',
        isInput: true,
        isOutput: false,
      ),
      AudioDevice(
        id: 'headset_bt',
        name: 'Bluetooth Headset',
        isInput: true,
        isOutput: true,
      ),
      AudioDevice(
        id: 'spk_desk',
        name: 'Desktop Speakers',
        isInput: false,
        isOutput: true,
      ),
    ];
  }

  static final List<AudioDevice> _demoAudioDevices = _buildDemoAudioDevices();

  SipSnapshot _snapshot = SipSnapshot(
    registrationStatus: RegistrationStatus.offline,
    audioDevices: _demoAudioDevices,
    isDemoMode: true,
  );

  @override
  SipSnapshot get currentSnapshot => _snapshot;

  @override
  Stream<SipSnapshot> get snapshots => _snapshotController.stream;

  @override
  Stream<CallLogEntry> get completedCalls => _completedCallController.stream;

  void _emit(SipSnapshot next) {
    if (_disposed) {
      return;
    }
    _snapshot = next;
    _snapshotController.add(next);
    _syncAudioMeter();
  }

  void _schedule(Duration delay, void Function() callback) {
    if (_disposed) {
      return;
    }
    late final Timer timer;
    timer = Timer(delay, () {
      _pendingTimers.remove(timer);
      if (!_disposed) {
        callback();
      }
    });
    _pendingTimers.add(timer);
  }

  void _syncAudioMeter() {
    final hasActiveCall =
        _snapshot.calls.any((c) => c.state == CallState.active);
    if (hasActiveCall && _audioMeterTimer == null) {
      _audioMeterTimer = Timer.periodic(const Duration(milliseconds: 140), (_) {
        if (_disposed) {
          return;
        }
        final active = _snapshot.calls.where((c) => c.state == CallState.active);
        if (active.isEmpty) {
          return;
        }
        final anyUnmuted = active.any((c) => !c.isMuted);
        final inLvl = anyUnmuted
            ? (0.15 + _random.nextDouble() * 0.72) * _snapshot.micVolume
            : 0.0;
        final outLvl =
            (0.20 + _random.nextDouble() * 0.68) * _snapshot.speakerVolume;
        _snapshot = _snapshot.copyWith(
          inputLevel: inLvl.clamp(0.0, 1.0),
          outputLevel: outLvl.clamp(0.0, 1.0),
        );
        _snapshotController.add(_snapshot);
      });
    } else if (!hasActiveCall && _audioMeterTimer != null) {
      _audioMeterTimer?.cancel();
      _audioMeterTimer = null;
      if (_snapshot.inputLevel != 0.0 || _snapshot.outputLevel != 0.0) {
        _snapshot = _snapshot.copyWith(inputLevel: 0.0, outputLevel: 0.0);
        _snapshotController.add(_snapshot);
      }
    }
  }

  @override
  Future<void> initialize(AppSettings settings) async {
    _settings = settings;
    _emit(
      _snapshot.copyWith(
        audioDevices: _demoAudioDevices,
        speakerVolume: settings.speakerVolume,
        micVolume: settings.micVolume,
        isDemoMode: true,
        clearEngineError: true,
      ),
    );
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    _settings = settings;
    _emit(
      _snapshot.copyWith(
        speakerVolume: settings.speakerVolume,
        micVolume: settings.micVolume,
      ),
    );
  }

  @override
  Future<void> registerAccount(SipAccount? account) async {
    final effectiveAccount = account ??
        const SipAccount(
          id: 'demo-default',
          label: 'Demo PBX',
          server: 'demo.materialsip.local',
          domain: 'demo.materialsip.local',
          username: '100',
          password: '',
          displayName: 'MaterialSIP Demo',
          isActive: true,
        );

    _emit(
      _snapshot.copyWith(
        activeAccount: effectiveAccount,
        registrationStatus: RegistrationStatus.registering,
        registrationCode: 0,
        registrationMessage: 'REGISTER sip:${effectiveAccount.effectiveDomain}',
        clearEngineError: true,
      ),
    );

    _schedule(registrationDelay, () {
      _emit(
        _snapshot.copyWith(
          activeAccount: effectiveAccount,
          registrationStatus: RegistrationStatus.registered,
          registrationCode: 200,
          registrationMessage: '200 OK',
        ),
      );
    });
  }

  @override
  Future<void> unregister() async {
    _emit(
      _snapshot.copyWith(
        registrationStatus: RegistrationStatus.offline,
        registrationCode: 0,
        registrationMessage: '',
      ),
    );
  }

  /// Simulates a registration failure (403 / 408) so users can inspect error recovery UI.
  void simulateRegistrationError({
    int code = 408,
    String message = '408 Request Timeout',
  }) {
    _emit(
      _snapshot.copyWith(
        registrationStatus: RegistrationStatus.error,
        registrationCode: code,
        registrationMessage: message,
      ),
    );
  }

  /// Restores registered state in demo mode.
  Future<void> restoreOnline() => registerAccount(_snapshot.activeAccount);

  /// Triggers a realistic incoming call session (including popup window flow).
  String simulateIncomingCall({String? number, String? name}) {
    final sample = _sampleCallers[_sampleCallerIdx % _sampleCallers.length];
    _sampleCallerIdx++;
    final callId = 'demo-in-${_nextCallSeq++}';
    final session = CallSession(
      callId: callId,
      accountId: _snapshot.activeAccount?.id ?? 'demo-default',
      remoteNumber: number ?? sample.$2,
      remoteName: name ?? sample.$1,
      direction: CallDirection.incoming,
      state: CallState.incoming,
      startedAt: DateTime.now(),
      sipStatusCode: 180,
      sipStatusText: '180 Ringing',
    );
    _emit(_snapshot.copyWith(calls: [..._snapshot.calls, session]));
    return callId;
  }

  @override
  Future<String?> makeCall(String destination, {String? displayName}) async {
    final cleanDest = destination.trim();
    if (cleanDest.isEmpty) {
      return null;
    }

    final prefix = _snapshot.activeAccount?.dialingPrefix.trim() ?? '';
    final target = (prefix.isNotEmpty && !cleanDest.startsWith(prefix))
        ? '$prefix$cleanDest'
        : cleanDest;

    // Hold any currently active non-conference calls before dialing a new line.
    final updatedCalls = _snapshot.calls.map((c) {
      if (c.state == CallState.active && !c.isInConference) {
        return c.copyWith(state: CallState.held, isHeld: true);
      }
      return c;
    }).toList();

    final callId = 'demo-out-${_nextCallSeq++}';
    final session = CallSession(
      callId: callId,
      accountId: _snapshot.activeAccount?.id ?? 'demo-default',
      remoteNumber: target,
      remoteName: displayName ?? '',
      direction: CallDirection.outgoing,
      state: CallState.dialing,
      startedAt: DateTime.now(),
      sipStatusCode: 100,
      sipStatusText: '100 Trying',
    );

    _emit(_snapshot.copyWith(calls: [...updatedCalls, session]));

    final ringingDelay = Duration(
      milliseconds: max(1, outboundAnswerDelay.inMilliseconds ~/ 3),
    );
    _schedule(ringingDelay, () {
      _updateCall(
        callId,
        (c) => c.state == CallState.dialing
            ? c.copyWith(
                state: CallState.ringing,
                sipStatusCode: 180,
                sipStatusText: '180 Ringing',
              )
            : c,
      );
    });

    _schedule(outboundAnswerDelay, () async {
      final exists = _snapshot.calls.any(
        (c) =>
            c.callId == callId &&
            (c.state == CallState.dialing || c.state == CallState.ringing),
      );
      if (!exists) {
        return;
      }
      _updateCall(
        callId,
        (c) => c.copyWith(
          state: CallState.active,
          connectedAt: DateTime.now(),
          sipStatusCode: 200,
          sipStatusText: '200 OK',
        ),
      );
      if (_settings.autoRecording) {
        await startRecording(
          callId,
          _settings.recordingFolder,
          _settings.recordingFormat,
        );
      }
    });

    return callId;
  }

  @override
  Future<void> answerCall(String callId) async {
    final target = _findCall(callId);
    if (target == null || target.state != CallState.incoming) {
      return;
    }

    final updated = _snapshot.calls.map((c) {
      if (c.callId == callId) {
        return c.copyWith(
          state: CallState.active,
          connectedAt: DateTime.now(),
          isHeld: false,
          sipStatusCode: 200,
          sipStatusText: '200 OK',
        );
      }
      if (c.state == CallState.active && !c.isInConference) {
        return c.copyWith(state: CallState.held, isHeld: true);
      }
      return c;
    }).toList();

    _emit(_snapshot.copyWith(calls: updated));

    if (_settings.autoRecording) {
      await startRecording(
        callId,
        _settings.recordingFolder,
        _settings.recordingFormat,
      );
    }
  }

  @override
  Future<void> declineCall(String callId) async {
    final target = _findCall(callId);
    if (target == null) {
      return;
    }
    _finishCall(
      target,
      directionOverride: target.direction == CallDirection.incoming
          ? CallDirection.missed
          : target.direction,
      sipInfo: '486 Busy Here',
    );
  }

  @override
  Future<void> hangupCall(String callId) async {
    final target = _findCall(callId);
    if (target == null) {
      return;
    }
    final missed =
        target.direction == CallDirection.incoming && target.connectedAt == null;
    _finishCall(
      target,
      directionOverride: missed ? CallDirection.missed : target.direction,
      sipInfo: missed ? '487 Request Terminated' : '200 OK',
    );
  }

  @override
  Future<void> hangupAll() async {
    final live = List<CallSession>.from(_snapshot.calls);
    for (final call in live) {
      await hangupCall(call.callId);
    }
  }

  @override
  Future<void> toggleMute(String callId) async {
    _updateCall(callId, (c) => c.copyWith(isMuted: !c.isMuted));
  }

  @override
  Future<void> toggleHold(String callId) async {
    final target = _findCall(callId);
    if (target == null || !target.isConnected) {
      return;
    }
    final willHold = !target.isHeld;

    final updated = _snapshot.calls.map((c) {
      if (c.callId == callId) {
        return c.copyWith(
          isHeld: willHold,
          state: willHold ? CallState.held : CallState.active,
        );
      }
      // Resuming a non-conference call places other non-conference active calls on hold.
      if (!willHold &&
          !target.isInConference &&
          c.state == CallState.active &&
          !c.isInConference) {
        return c.copyWith(isHeld: true, state: CallState.held);
      }
      return c;
    }).toList();

    _emit(_snapshot.copyWith(calls: updated));
  }

  @override
  Future<void> sendDtmf(String callId, String digits) async {
    if (digits.isEmpty) {
      return;
    }
    _updateCall(
      callId,
      (c) => c.copyWith(sipStatusText: 'DTMF $digits'),
    );
  }

  @override
  Future<void> blindTransfer(String callId, String destination) async {
    final target = _findCall(callId);
    if (target == null || destination.trim().isEmpty) {
      return;
    }
    _finishCall(
      target,
      sipInfo: '202 Accepted (Transferred to ${destination.trim()})',
    );
  }

  @override
  Future<void> attendedTransfer(
    String sourceCallId,
    String targetCallId,
  ) async {
    final source = _findCall(sourceCallId);
    final dest = _findCall(targetCallId);
    if (source == null || dest == null || sourceCallId == targetCallId) {
      return;
    }
    _finishCall(
      source,
      sipInfo: '200 OK (Attended transfer -> ${dest.remoteNumber})',
    );
    _finishCall(
      dest,
      sipInfo: '200 OK (Connected to ${source.remoteNumber})',
    );
  }

  @override
  Future<void> mergeConference() async {
    final connected = _snapshot.calls.where((c) => c.isConnected).toList();
    if (connected.length < 2) {
      return;
    }
    final updated = _snapshot.calls.map((c) {
      if (c.isConnected) {
        return c.copyWith(
          isInConference: true,
          isHeld: false,
          state: CallState.active,
        );
      }
      return c;
    }).toList();
    _emit(_snapshot.copyWith(calls: updated));
  }

  @override
  Future<void> splitFromConference(String callId) async {
    final updated = _snapshot.calls.map((c) {
      if (c.callId == callId) {
        return c.copyWith(
          isInConference: false,
          isHeld: true,
          state: CallState.held,
        );
      }
      return c;
    }).toList();

    // If only 1 participant remains marked in conference, clear its conference flag.
    final remainingInConf = updated.where((c) => c.isInConference).length;
    final normalized = remainingInConf < 2
        ? updated.map((c) => c.copyWith(isInConference: false)).toList()
        : updated;
    _emit(_snapshot.copyWith(calls: normalized));
  }

  @override
  Future<String?> startRecording(
    String callId,
    String folderPath,
    RecordingFormat format,
  ) async {
    final target = _findCall(callId);
    if (target == null || !target.isConnected) {
      return null;
    }

    final safeNumber = target.remoteNumber.replaceAll(RegExp(r'[^0-9A-Za-z_+-]'), '_');
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final ext = format == RecordingFormat.mp3 ? 'mp3' : 'wav';
    final baseDir = folderPath.trim().isNotEmpty
        ? folderPath.trim()
        : p.join(Directory.systemTemp.path, 'MaterialSIP_Recordings');
    final filePath = p.join(baseDir, 'call_${stamp}_$safeNumber.$ext');

    try {
      await Directory(baseDir).create(recursive: true);
      if (format == RecordingFormat.wav) {
        await File(filePath).writeAsBytes(_buildSilentWavBytes());
      } else {
        await File(filePath).writeAsBytes(Uint8List(0));
      }
    } catch (_) {
      // Keep recording state functional even if disk folder is read-only.
    }

    _updateCall(
      callId,
      (c) => c.copyWith(isRecording: true, recordingPath: filePath),
    );
    return filePath;
  }

  @override
  Future<String?> stopRecording(String callId) async {
    final target = _findCall(callId);
    if (target == null || !target.isRecording) {
      return null;
    }
    final savedPath = target.recordingPath;
    _updateCall(
      callId,
      (c) => c.copyWith(isRecording: false, clearRecordingPath: true),
    );
    return savedPath;
  }

  @override
  Future<void> setSpeakerVolume(double value) async {
    _emit(_snapshot.copyWith(speakerVolume: value.clamp(0.0, 1.0)));
  }

  @override
  Future<void> setMicVolume(double value) async {
    _emit(_snapshot.copyWith(micVolume: value.clamp(0.0, 1.0)));
  }

  @override
  Future<void> setAudioDevices({
    String? inputId,
    String? outputId,
    String? ringId,
  }) async {
    // Stored via settings; demo engine uses simulated WASAPI devices.
  }

  @override
  Future<List<AudioDevice>> refreshAudioDevices() async {
    _emit(_snapshot.copyWith(audioDevices: _demoAudioDevices));
    return _demoAudioDevices;
  }

  CallSession? _findCall(String callId) {
    for (final c in _snapshot.calls) {
      if (c.callId == callId) {
        return c;
      }
    }
    return null;
  }

  void _updateCall(
    String callId,
    CallSession Function(CallSession current) transform,
  ) {
    final updated = _snapshot.calls
        .map((c) => c.callId == callId ? transform(c) : c)
        .toList();
    _emit(_snapshot.copyWith(calls: updated));
  }

  void _finishCall(
    CallSession session, {
    CallDirection? directionOverride,
    required String sipInfo,
  }) {
    final now = DateTime.now();
    final durationSec = session.durationAt(now).inSeconds;
    final entry = CallLogEntry(
      id: 'log-${now.microsecondsSinceEpoch}-${session.callId}',
      callId: session.callId,
      number: session.remoteNumber,
      name: session.remoteName,
      direction: directionOverride ?? session.direction,
      timestamp: session.startedAt,
      durationSeconds: durationSec,
      sipInfo: sipInfo,
      accountLabel: _snapshot.activeAccount?.title ?? 'Demo PBX',
    );

    var remaining =
        _snapshot.calls.where((c) => c.callId != session.callId).toList();
    final remainingConf = remaining.where((c) => c.isInConference).length;
    if (remainingConf < 2) {
      remaining =
          remaining.map((c) => c.copyWith(isInConference: false)).toList();
    }

    _emit(_snapshot.copyWith(calls: remaining));
    if (!_disposed) {
      _completedCallController.add(entry);
    }
  }

  /// Minimal valid 16kHz 16-bit mono PCM WAV header (0.25s silence).
  Uint8List _buildSilentWavBytes() {
    const sampleRate = 16000;
    const numSamples = 4000;
    const dataSize = numSamples * 2;
    final bytes = ByteData(44 + dataSize);
    void writeAscii(int offset, String text) {
      for (var i = 0; i < text.length; i++) {
        bytes.setUint8(offset + i, text.codeUnitAt(i));
      }
    }

    writeAscii(0, 'RIFF');
    bytes.setUint32(4, 36 + dataSize, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    bytes.setUint32(16, 16, Endian.little);
    bytes.setUint16(20, 1, Endian.little); // PCM
    bytes.setUint16(22, 1, Endian.little); // Mono
    bytes.setUint32(24, sampleRate, Endian.little);
    bytes.setUint32(28, sampleRate * 2, Endian.little);
    bytes.setUint16(32, 2, Endian.little);
    bytes.setUint16(34, 16, Endian.little);
    writeAscii(36, 'data');
    bytes.setUint32(40, dataSize, Endian.little);
    return bytes.buffer.asUint8List();
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    for (final timer in _pendingTimers) {
      timer.cancel();
    }
    _pendingTimers.clear();
    _audioMeterTimer?.cancel();
    await _snapshotController.close();
    await _completedCallController.close();
  }
}
