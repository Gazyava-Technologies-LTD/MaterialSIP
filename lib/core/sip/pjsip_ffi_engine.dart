import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;

import '../models/sip_models.dart';
import 'sip_engine.dart';

typedef _EventCallbackNative = Void Function(Pointer<Utf8> jsonEvent);

typedef _MsipInitNative = Int32 Function(
  Pointer<Utf8> configJson,
  Pointer<NativeFunction<_EventCallbackNative>> callback,
);
typedef _MsipInitDart = int Function(
  Pointer<Utf8> configJson,
  Pointer<NativeFunction<_EventCallbackNative>> callback,
);

typedef _MsipVoidNative = Void Function();
typedef _MsipVoidDart = void Function();

typedef _MsipJsonCmdNative = Int32 Function(Pointer<Utf8> jsonPayload);
typedef _MsipJsonCmdDart = int Function(Pointer<Utf8> jsonPayload);

typedef _MsipJsonQueryNative = Pointer<Utf8> Function();
typedef _MsipJsonQueryDart = Pointer<Utf8> Function();

typedef _MsipFreeStrNative = Void Function(Pointer<Utf8> str);
typedef _MsipFreeStrDart = void Function(Pointer<Utf8> str);

/// Native PJSIP (`pjsua2`) engine connected through `materialsip_core` C-ABI
/// (`materialsip_core.dll` on Windows, `libmaterialsip_core.so` on Linux).
class PjsipFfiEngine implements SipEngine {
  PjsipFfiEngine({this.customLibraryPath});

  final String? customLibraryPath;
  final _snapshotController = StreamController<SipSnapshot>.broadcast();
  final _completedCallController = StreamController<CallLogEntry>.broadcast();

  static bool? _cachedSystemLibraryAvailable;

  DynamicLibrary? _lib;
  NativeCallable<_EventCallbackNative>? _nativeCallback;
  _MsipInitDart? _msipInit;
  _MsipVoidDart? _msipShutdown;
  _MsipJsonCmdDart? _msipCommand;
  _MsipJsonQueryDart? _msipListAudioDevices;
  _MsipFreeStrDart? _msipFreeString;

  bool _initialized = false;
  bool _disposed = false;
  SipSnapshot _snapshot = const SipSnapshot(
    registrationStatus: RegistrationStatus.offline,
    isDemoMode: false,
  );

  /// Platform-specific native library file name.
  static String get libraryFileName {
    if (Platform.isWindows) {
      return 'materialsip_core.dll';
    }
    if (Platform.isMacOS) {
      return 'libmaterialsip_core.dylib';
    }
    return 'libmaterialsip_core.so';
  }

  /// Resolves candidate paths where the native SIP core shared library may live.
  static List<String> candidateLibraryPaths({
    bool? isWindowsOverride,
    bool? isAndroidOverride,
    String? executablePath,
    String? currentDir,
  }) {
    final isWin = isWindowsOverride ?? Platform.isWindows;
    final isAndroid = isAndroidOverride ?? Platform.isAndroid;
    if (isAndroid) {
      return const ['libmaterialsip_core.so'];
    }
    final exeDir = p.dirname(executablePath ?? Platform.resolvedExecutable);
    final cwd = currentDir ?? Directory.current.path;
    if (isWin) {
      return [
        p.join(exeDir, 'materialsip_core.dll'),
        p.join(cwd, 'native', 'prebuilt', 'windows-x64', 'materialsip_core.dll'),
        'materialsip_core.dll',
      ];
    }
    const soName = 'libmaterialsip_core.so';
    return [
      p.join(exeDir, 'lib', soName),
      p.join(exeDir, soName),
      p.join(cwd, 'native', 'prebuilt', 'linux-x64', soName),
      p.join(cwd, 'native', 'prebuilt', 'linux-arm64', soName),
      '/usr/lib/materialsip/lib/$soName',
      '/usr/local/lib/$soName',
      soName,
    ];
  }

  /// Checks whether the prebuilt PJSIP native core library is available.
  static bool isNativeLibraryAvailable({String? customPath}) {
    if (customPath != null && File(customPath).existsSync()) {
      return true;
    }
    for (final candidate in candidateLibraryPaths()) {
      if (File(candidate).existsSync()) {
        return true;
      }
    }
    if (!Platform.isWindows) {
      if (_cachedSystemLibraryAvailable != null) {
        return _cachedSystemLibraryAvailable!;
      }
      try {
        DynamicLibrary.open(libraryFileName);
        _cachedSystemLibraryAvailable = true;
      } catch (_) {
        _cachedSystemLibraryAvailable = false;
      }
      return _cachedSystemLibraryAvailable!;
    }
    return false;
  }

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
  }

  @override
  Future<void> initialize(AppSettings settings) async {
    if (_initialized) {
      await updateSettings(settings);
      return;
    }

    final loaded = _loadLibrary();
    if (!loaded) {
      _cachedSystemLibraryAvailable = false;
      _emit(
        _snapshot.copyWith(
          registrationStatus: RegistrationStatus.error,
          engineError: '$libraryFileName not found',
          isDemoMode: false,
        ),
      );
      return;
    }
    _cachedSystemLibraryAvailable = true;

    _nativeCallback = NativeCallable<_EventCallbackNative>.listener(
      _onNativeEvent,
    );

    final configPayload = jsonEncode({
      'stunServer': settings.enableStun ? settings.stunServer : '',
      'vad': settings.vadEnabled,
      'ec': settings.ecEnabled,
      'codecs': settings.enabledCodecs,
      'speakerVolume': settings.speakerVolume,
      'micVolume': settings.micVolume,
    });
    final configPtr = configPayload.toNativeUtf8();
    try {
      final rc = _msipInit!(configPtr, _nativeCallback!.nativeFunction);
      if (rc != 0) {
        _emit(
          _snapshot.copyWith(
            registrationStatus: RegistrationStatus.error,
            engineError: 'PJSIP init failed (code $rc)',
          ),
        );
        return;
      }
      _initialized = true;
      final devices = await refreshAudioDevices();
      await setAudioDevices(
        inputId: settings.audioInputDeviceId,
        outputId: settings.audioOutputDeviceId,
        ringId: settings.audioRingDeviceId,
      );
      _emit(
        _snapshot.copyWith(
          audioDevices: devices,
          speakerVolume: settings.speakerVolume,
          micVolume: settings.micVolume,
          clearEngineError: true,
        ),
      );
    } finally {
      calloc.free(configPtr);
    }
  }

  bool _loadLibrary() {
    if (_lib != null) {
      return true;
    }
    final candidates = [
      ?customLibraryPath,
      ...candidateLibraryPaths(),
    ];
    for (final path in candidates) {
      try {
        _lib = DynamicLibrary.open(path);
        _msipInit = _lib!.lookupFunction<_MsipInitNative, _MsipInitDart>('msip_init');
        _msipShutdown =
            _lib!.lookupFunction<_MsipVoidNative, _MsipVoidDart>('msip_shutdown');
        _msipCommand =
            _lib!.lookupFunction<_MsipJsonCmdNative, _MsipJsonCmdDart>('msip_command');
        _msipListAudioDevices = _lib!
            .lookupFunction<_MsipJsonQueryNative, _MsipJsonQueryDart>(
          'msip_list_audio_devices',
        );
        _msipFreeString =
            _lib!.lookupFunction<_MsipFreeStrNative, _MsipFreeStrDart>(
          'msip_free_string',
        );
        return true;
      } catch (_) {
        _lib = null;
      }
    }
    return false;
  }

  int _sendCommand(String action, [Map<String, Object?> params = const {}]) {
    if (!_initialized || _msipCommand == null) {
      return -1;
    }
    final payload = jsonEncode({'action': action, ...params});
    final ptr = payload.toNativeUtf8();
    try {
      return _msipCommand!(ptr);
    } finally {
      calloc.free(ptr);
    }
  }

  void _onNativeEvent(Pointer<Utf8> rawJson) {
    if (rawJson == nullptr) {
      return;
    }
    String text;
    try {
      text = rawJson.toDartString();
    } finally {
      _msipFreeString?.call(rawJson);
    }

    if (_disposed) {
      return;
    }

    try {
      final event = jsonDecode(text) as Map<String, Object?>;
      final type = event['type'] as String? ?? '';
      switch (type) {
        case 'registration':
          final statusStr = event['status'] as String? ?? 'offline';
          final code = (event['code'] as num?)?.toInt() ?? 0;
          final reason = event['reason'] as String? ?? '';
          final status = RegistrationStatus.values.firstWhere(
            (e) => e.name == statusStr,
            orElse: () => RegistrationStatus.offline,
          );
          _emit(
            _snapshot.copyWith(
              registrationStatus: status,
              registrationCode: code,
              registrationMessage: reason,
            ),
          );
        case 'call_state':
          _handleCallStateEvent(event);
        case 'audio_levels':
          final input = ((event['input'] as num?) ?? 0.0).toDouble();
          final output = ((event['output'] as num?) ?? 0.0).toDouble();
          _emit(
            _snapshot.copyWith(
              inputLevel: input.clamp(0.0, 1.0),
              outputLevel: output.clamp(0.0, 1.0),
            ),
          );
        case 'error':
          _emit(
            _snapshot.copyWith(
              engineError: event['message'] as String? ?? 'Native SIP error',
            ),
          );
      }
    } catch (_) {
      // Ignore malformed native payload to preserve UI stability.
    }
  }

  void _handleCallStateEvent(Map<String, Object?> event) {
    final callId = event['callId']?.toString() ?? '';
    if (callId.isEmpty) {
      return;
    }
    final stateName = event['state'] as String? ?? 'ended';
    final state = CallState.values.firstWhere(
      (s) => s.name == stateName,
      orElse: () => CallState.ended,
    );
    final remoteNumber = event['remoteNumber'] as String? ?? '';
    final remoteName = event['remoteName'] as String? ?? '';
    final directionName = event['direction'] as String? ?? 'outgoing';
    final direction = CallDirection.values.firstWhere(
      (d) => d.name == directionName,
      orElse: () => CallDirection.outgoing,
    );
    final code = (event['code'] as num?)?.toInt() ?? 0;
    final reason = event['reason'] as String? ?? '';
    final isMuted = (event['isMuted'] as bool?) ?? false;
    final isHeld = (event['isHeld'] as bool?) ?? (state == CallState.held);
    final isInConf = (event['isInConference'] as bool?) ?? false;
    final isRec = (event['isRecording'] as bool?) ?? false;
    final recPath = event['recordingPath'] as String?;
    final codec = event['codec'] as String? ?? 'opus/16000';

    final existingIdx = _snapshot.calls.indexWhere((c) => c.callId == callId);
    final existing = existingIdx >= 0 ? _snapshot.calls[existingIdx] : null;

    if (state == CallState.ended || state == CallState.failed) {
      final now = DateTime.now();
      final durationSec = existing?.durationAt(now).inSeconds ?? 0;
      final missed = (existing?.direction ?? direction) == CallDirection.incoming &&
          existing?.connectedAt == null;
      final remaining =
          _snapshot.calls.where((c) => c.callId != callId).toList();
      _emit(_snapshot.copyWith(calls: remaining));
      _completedCallController.add(
        CallLogEntry(
          id: 'log-${now.microsecondsSinceEpoch}-$callId',
          callId: callId,
          number: remoteNumber.isNotEmpty
              ? remoteNumber
              : (existing?.remoteNumber ?? ''),
          name:
              remoteName.isNotEmpty ? remoteName : (existing?.remoteName ?? ''),
          direction: missed ? CallDirection.missed : (existing?.direction ?? direction),
          timestamp: existing?.startedAt ?? now,
          durationSeconds: durationSec,
          sipInfo: '$code $reason'.trim(),
          accountLabel: _snapshot.activeAccount?.title ?? '',
        ),
      );
      return;
    }

    final updatedSession = (existing ??
            CallSession(
              callId: callId,
              accountId: _snapshot.activeAccount?.id ?? '',
              remoteNumber: remoteNumber,
              remoteName: remoteName,
              direction: direction,
              state: state,
              startedAt: DateTime.now(),
            ))
        .copyWith(
          remoteNumber: remoteNumber.isNotEmpty ? remoteNumber : null,
          remoteName: remoteName.isNotEmpty ? remoteName : null,
          state: state,
          connectedAt: (state == CallState.active && existing?.connectedAt == null)
              ? DateTime.now()
              : existing?.connectedAt,
          isMuted: isMuted,
          isHeld: isHeld,
          isInConference: isInConf,
          isRecording: isRec,
          recordingPath: recPath,
          sipStatusCode: code,
          sipStatusText: reason,
          codec: codec,
        );

    final nextCalls = List<CallSession>.from(_snapshot.calls);
    if (existingIdx >= 0) {
      nextCalls[existingIdx] = updatedSession;
    } else {
      nextCalls.add(updatedSession);
    }
    _emit(_snapshot.copyWith(calls: nextCalls));
  }

  @override
  Future<void> updateSettings(AppSettings settings) async {
    _sendCommand('update_settings', {
      'vad': settings.vadEnabled,
      'ec': settings.ecEnabled,
      'codecs': settings.enabledCodecs,
      'speakerVolume': settings.speakerVolume,
      'micVolume': settings.micVolume,
      'micBoost': settings.micBoost,
    });
  }

  @override
  Future<void> registerAccount(SipAccount? account) async {
    if (account == null) {
      await unregister();
      _emit(
        _snapshot.copyWith(
          registrationStatus: RegistrationStatus.noAccount,
          clearActiveAccount: true,
        ),
      );
      return;
    }

    if (!_initialized) {
      _emit(
        _snapshot.copyWith(
          activeAccount: account,
          registrationStatus: RegistrationStatus.error,
          engineError: _snapshot.engineError ?? '$libraryFileName not found',
        ),
      );
      return;
    }

    _emit(
      _snapshot.copyWith(
        activeAccount: account,
        registrationStatus: RegistrationStatus.registering,
      ),
    );
    _sendCommand('register_account', {
      'id': account.id,
      'server': account.server,
      'proxy': account.proxy,
      'domain': account.effectiveDomain,
      'username': account.username,
      'authId': account.authId.isNotEmpty ? account.authId : account.username,
      'password': account.password,
      'displayName': account.displayName,
      'transport': account.transport.name,
      'srtp': account.srtp.name,
      'ice': account.ice,
      'publishPresence': account.publishPresence,
      'allowRewrite': account.allowRewrite,
      'disableSessionTimer': account.disableSessionTimer,
      'registerRefreshSec': account.registerRefreshSec,
      'keepAliveSec': account.keepAliveSec,
    });
  }

  @override
  Future<void> unregister() async {
    _sendCommand('unregister');
    _emit(_snapshot.copyWith(registrationStatus: RegistrationStatus.offline));
  }

  @override
  Future<String?> makeCall(String destination, {String? displayName}) async {
    final clean = destination.trim();
    if (clean.isEmpty) {
      return null;
    }
    final prefix = _snapshot.activeAccount?.dialingPrefix.trim() ?? '';
    final target =
        (prefix.isNotEmpty && !clean.startsWith(prefix)) ? '$prefix$clean' : clean;
    final rc = _sendCommand('make_call', {
      'destination': target,
      'displayName': displayName ?? '',
    });
    return rc == 0 ? target : null;
  }

  @override
  Future<void> answerCall(String callId) async =>
      _sendCommand('answer_call', {'callId': callId});

  @override
  Future<void> declineCall(String callId) async =>
      _sendCommand('decline_call', {'callId': callId});

  @override
  Future<void> hangupCall(String callId) async =>
      _sendCommand('hangup_call', {'callId': callId});

  @override
  Future<void> hangupAll() async => _sendCommand('hangup_all');

  @override
  Future<void> toggleMute(String callId) async {
    final call = _snapshot.calls.where((c) => c.callId == callId).firstOrNull;
    final nextMute = !(call?.isMuted ?? false);
    _sendCommand('set_mute', {'callId': callId, 'muted': nextMute});
  }

  @override
  Future<void> toggleHold(String callId) async {
    final call = _snapshot.calls.where((c) => c.callId == callId).firstOrNull;
    final nextHold = !(call?.isHeld ?? false);
    _sendCommand('set_hold', {'callId': callId, 'held': nextHold});
  }

  @override
  Future<void> sendDtmf(String callId, String digits) async =>
      _sendCommand('send_dtmf', {'callId': callId, 'digits': digits});

  @override
  Future<void> blindTransfer(String callId, String destination) async =>
      _sendCommand('blind_transfer', {
        'callId': callId,
        'destination': destination.trim(),
      });

  @override
  Future<void> attendedTransfer(String sourceCallId, String targetCallId) async =>
      _sendCommand('attended_transfer', {
        'sourceCallId': sourceCallId,
        'targetCallId': targetCallId,
      });

  @override
  Future<void> mergeConference() async => _sendCommand('merge_conference');

  @override
  Future<void> splitFromConference(String callId) async =>
      _sendCommand('split_conference', {'callId': callId});

  @override
  Future<String?> startRecording(
    String callId,
    String folderPath,
    RecordingFormat format,
  ) async {
    final baseDir = folderPath.trim().isNotEmpty
        ? folderPath.trim()
        : p.join(Directory.systemTemp.path, 'MaterialSIP_Recordings');
    await Directory(baseDir).create(recursive: true);
    final stamp = DateTime.now().millisecondsSinceEpoch;
    final ext = format == RecordingFormat.mp3 ? 'mp3' : 'wav';
    final filePath = p.join(baseDir, 'call_${stamp}_$callId.$ext');
    final rc = _sendCommand('start_recording', {
      'callId': callId,
      'filePath': filePath,
      'format': format.name,
    });
    return rc == 0 ? filePath : null;
  }

  @override
  Future<String?> stopRecording(String callId) async {
    final existing = _snapshot.calls.where((c) => c.callId == callId).firstOrNull;
    _sendCommand('stop_recording', {'callId': callId});
    return existing?.recordingPath;
  }

  @override
  Future<void> setSpeakerVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    _sendCommand('set_speaker_volume', {'volume': clamped});
    _emit(_snapshot.copyWith(speakerVolume: clamped));
  }

  @override
  Future<void> setMicVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    _sendCommand('set_mic_volume', {'volume': clamped});
    _emit(_snapshot.copyWith(micVolume: clamped));
  }

  @override
  Future<void> setAudioDevices({
    String? inputId,
    String? outputId,
    String? ringId,
  }) async {
    _sendCommand('set_audio_devices', {
      'inputId': ?inputId,
      'outputId': ?outputId,
      'ringId': ?ringId,
    });
  }

  @override
  Future<List<AudioDevice>> refreshAudioDevices() async {
    if (!_initialized || _msipListAudioDevices == null) {
      return const [];
    }
    final ptr = _msipListAudioDevices!();
    if (ptr == nullptr) {
      return const [];
    }
    String jsonText;
    try {
      jsonText = ptr.toDartString();
    } finally {
      _msipFreeString?.call(ptr);
    }
    try {
      final list = (jsonDecode(jsonText) as List<Object?>)
          .whereType<Map<String, Object?>>()
          .map(
            (m) => AudioDevice(
              id: m['id']?.toString() ?? 'default',
              name: m['name'] as String? ?? 'Audio Device',
              isInput: (m['isInput'] as bool?) ?? false,
              isOutput: (m['isOutput'] as bool?) ?? false,
              isDefault: (m['isDefault'] as bool?) ?? false,
            ),
          )
          .toList();
      _emit(_snapshot.copyWith(audioDevices: list));
      return list;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    if (_initialized) {
      _msipShutdown?.call();
      _initialized = false;
    }
    _nativeCallback?.close();
    _nativeCallback = null;
    await _snapshotController.close();
    await _completedCallController.close();
  }
}
