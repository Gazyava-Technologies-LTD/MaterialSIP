import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../app/windows_accent.dart';
import 'models/sip_models.dart';
import 'sip/demo_sip_engine.dart';
import 'sip/pjsip_ffi_engine.dart';
import 'sip/sip_engine.dart';
import 'storage/app_database.dart';

/// Central reactive controller coordinating local SQLite storage,
/// the active [SipEngine] (PJSIP FFI or Demo simulator), and theme/locale settings.
class AppController extends ChangeNotifier {
  AppController({
    required AppDatabase database,
    SipEngine Function(SipEngineMode mode)? engineFactory,
    Color? initialWindowsAccent,
  })  : _db = database,
        _engineFactory = engineFactory ?? _defaultEngineFactory,
        _windowsAccent =
            initialWindowsAccent ?? WindowsAccentColor.readSystemAccent();

  final AppDatabase _db;
  final SipEngine Function(SipEngineMode mode) _engineFactory;
  final Color? _windowsAccent;

  SipEngine? _engine;
  StreamSubscription<SipSnapshot>? _snapshotSub;
  StreamSubscription<CallLogEntry>? _completedCallSub;

  AppSettings _settings = const AppSettings();
  List<SipAccount> _accounts = const [];
  List<CallLogEntry> _callLogs = const [];
  List<Contact> _contacts = const [];
  SipSnapshot _snapshot = const SipSnapshot();
  bool _ready = false;
  bool _disposed = false;
  String _dialInput = '';
  bool _callStageMinimized = false;
  bool _speakerphoneEnabled = false;

  /// Optional desktop integration hook notified when registration/call status changes.
  void Function(SipSnapshot snapshot)? onSnapshotUpdated;

  /// Optional local keypad DTMF audio feedback hook.
  void Function(String digit)? onPlayDtmfTone;

  /// Optional call hangup tone hook (MicroSIP-style 1200 Hz beep on disconnect).
  void Function()? onPlayHangupTone;

  /// Optional mobile audio permission hook invoked before starting or answering a call.
  Future<bool> Function()? onEnsureAudioPermission;

  /// Optional mobile call audio mode hook (MODE_IN_COMMUNICATION + speakerphone routing).
  void Function(bool inCall, bool speakerphone)? onCallAudioModeChanged;

  static SipEngine _defaultEngineFactory(SipEngineMode mode) {
    return switch (mode) {
      SipEngineMode.pjsip => PjsipFfiEngine(),
      SipEngineMode.demo => DemoSipEngine(),
    };
  }

  bool get isReady => _ready;
  AppSettings get settings => _settings;
  List<SipAccount> get accounts => _accounts;
  List<CallLogEntry> get callLogs => _callLogs;
  List<Contact> get contacts => _contacts;
  SipSnapshot get snapshot => _engine?.currentSnapshot ?? _snapshot;
  String get dialInput => _dialInput;
  bool get callStageMinimized => _callStageMinimized;
  bool get speakerphoneEnabled => _speakerphoneEnabled;
  Color? get windowsAccentColor => _windowsAccent;

  bool get isNativePjsipAvailable => PjsipFfiEngine.isNativeLibraryAvailable();

  Color get effectiveSeedColor =>
      (_settings.useWindowsAccent && _windowsAccent != null)
          ? _windowsAccent
          : _settings.manualSeedColor;

  SipAccount? get activeAccount {
    for (final a in _accounts) {
      if (a.isActive) {
        return a;
      }
    }
    return _accounts.isNotEmpty ? _accounts.first : null;
  }

  DemoSipEngine? get demoEngine =>
      _engine is DemoSipEngine ? _engine as DemoSipEngine : null;

  Future<void> init() async {
    _settings = await _db.loadSettings();
    _accounts = await _db.loadAccounts();
    _callLogs = await _db.loadCallLogs();
    _contacts = await _db.loadContacts();

    // Seed welcoming sample contacts/logs ONLY in fresh Demo mode when empty?
    // Keep clean empty state unless user calls or adds contacts, so empty states work honestly.
    await _attachEngine(_settings.engineMode);
    _ready = true;
    notifyListeners();
  }

  Future<void> _attachEngine(SipEngineMode mode) async {
    await _snapshotSub?.cancel();
    await _completedCallSub?.cancel();
    await _engine?.dispose();

    final engine = _engineFactory(mode);
    _engine = engine;
    _snapshot = engine.currentSnapshot;

    _snapshotSub = engine.snapshots.listen((snap) {
      if (_disposed) {
        return;
      }
      final hadLive = _snapshot.liveCalls.isNotEmpty;
      final hasLive = snap.liveCalls.isNotEmpty;
      if (!hadLive && hasLive) {
        _callStageMinimized = false;
        onCallAudioModeChanged?.call(true, _speakerphoneEnabled);
      } else if (hadLive && !hasLive) {
        _callStageMinimized = false;
        _speakerphoneEnabled = false;
        onCallAudioModeChanged?.call(false, false);
      } else if (!hasLive) {
        _callStageMinimized = false;
      }
      _snapshot = snap;
      onSnapshotUpdated?.call(snap);
      notifyListeners();
    });

    _completedCallSub = engine.completedCalls.listen((entry) async {
      final matchedName = entry.name.isNotEmpty
          ? entry.name
          : _lookupContactName(entry.number);
      final enriched = CallLogEntry(
        id: entry.id,
        callId: entry.callId,
        number: entry.number,
        name: matchedName,
        direction: entry.direction,
        timestamp: entry.timestamp,
        durationSeconds: entry.durationSeconds,
        sipInfo: entry.sipInfo,
        accountLabel: entry.accountLabel,
      );
      await _db.insertCallLog(enriched);
      if (_disposed) {
        return;
      }
      _callLogs = [enriched, ..._callLogs];
      if (enriched.direction != CallDirection.missed) {
        onPlayHangupTone?.call();
      }
      notifyListeners();
    });

    await engine.initialize(_settings);
    if (mode == SipEngineMode.demo || activeAccount != null) {
      await engine.registerAccount(activeAccount);
    } else {
      _snapshot = engine.currentSnapshot.copyWith(
        registrationStatus: RegistrationStatus.noAccount,
      );
      onSnapshotUpdated?.call(_snapshot);
    }
  }

  String _lookupContactName(String number) {
    final normalized = number.replaceAll(RegExp(r'\s+'), '');
    for (final c in _contacts) {
      if (c.number.replaceAll(RegExp(r'\s+'), '') == normalized) {
        return c.name;
      }
    }
    return '';
  }

  // --- Dialer input ---

  void setDialInput(String value) {
    if (_dialInput == value) {
      return;
    }
    if (value.length == _dialInput.length + 1 && value.startsWith(_dialInput)) {
      onPlayDtmfTone?.call(value[value.length - 1]);
    }
    _dialInput = value;
    notifyListeners();
  }

  void appendDialChar(String ch) {
    _dialInput += ch;
    onPlayDtmfTone?.call(ch);
    final activeCall = snapshot.primaryCall;
    if (activeCall != null && activeCall.state == CallState.active) {
      _engine?.sendDtmf(activeCall.callId, ch);
    }
    notifyListeners();
  }

  void backspaceDialInput() {
    if (_dialInput.isEmpty) {
      return;
    }
    _dialInput = _dialInput.substring(0, _dialInput.length - 1);
    notifyListeners();
  }

  void clearDialInput() {
    if (_dialInput.isEmpty) {
      return;
    }
    _dialInput = '';
    notifyListeners();
  }

  void setCallStageMinimized(bool minimized) {
    if (_callStageMinimized == minimized) {
      return;
    }
    _callStageMinimized = minimized;
    notifyListeners();
  }

  // --- Call actions ---

  Future<String?> dial(String destination, {String? displayName}) async {
    final trimmed = destination.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    if (onEnsureAudioPermission != null) {
      await onEnsureAudioPermission!();
    }
    final resolvedName =
        (displayName != null && displayName.isNotEmpty)
            ? displayName
            : _lookupContactName(trimmed);
    _callStageMinimized = false;
    final callId = await _engine?.makeCall(trimmed, displayName: resolvedName);
    if (callId != null) {
      _dialInput = '';
      notifyListeners();
    }
    return callId;
  }

  Future<void> redialLast() async {
    for (final log in _callLogs) {
      if (log.number.isNotEmpty) {
        await dial(log.number, displayName: log.name);
        return;
      }
    }
  }

  Future<void> answerCall(String callId) async {
    if (onEnsureAudioPermission != null) {
      await onEnsureAudioPermission!();
    }
    _callStageMinimized = false;
    await _engine?.answerCall(callId);
    notifyListeners();
  }

  void toggleSpeakerphone() {
    _speakerphoneEnabled = !_speakerphoneEnabled;
    onCallAudioModeChanged?.call(
      snapshot.liveCalls.isNotEmpty,
      _speakerphoneEnabled,
    );
    notifyListeners();
  }

  Future<void> declineCall(String callId) =>
      _engine?.declineCall(callId) ?? Future.value();

  Future<void> hangupCall(String callId) =>
      _engine?.hangupCall(callId) ?? Future.value();

  Future<void> hangupAll() => _engine?.hangupAll() ?? Future.value();

  Future<void> toggleMute(String callId) =>
      _engine?.toggleMute(callId) ?? Future.value();

  Future<void> toggleHold(String callId) =>
      _engine?.toggleHold(callId) ?? Future.value();

  Future<void> sendDtmf(String callId, String digits) {
    if (digits.isNotEmpty) {
      onPlayDtmfTone?.call(digits[0]);
    }
    return _engine?.sendDtmf(callId, digits) ?? Future.value();
  }

  Future<void> blindTransfer(String callId, String destination) =>
      _engine?.blindTransfer(callId, destination) ?? Future.value();

  Future<void> attendedTransfer(String sourceCallId, String targetCallId) =>
      _engine?.attendedTransfer(sourceCallId, targetCallId) ?? Future.value();

  Future<void> mergeConference() =>
      _engine?.mergeConference() ?? Future.value();

  Future<void> splitFromConference(String callId) =>
      _engine?.splitFromConference(callId) ?? Future.value();

  Future<String?> toggleRecording(String callId) async {
    final call = snapshot.calls.where((c) => c.callId == callId).firstOrNull;
    if (call == null) {
      return null;
    }
    if (call.isRecording) {
      return _engine?.stopRecording(callId);
    }
    return _engine?.startRecording(
      callId,
      _settings.recordingFolder,
      _settings.recordingFormat,
    );
  }

  Future<void> setSpeakerVolume(double volume) async {
    _settings = _settings.copyWith(speakerVolume: volume.clamp(0.0, 1.0));
    await _engine?.setSpeakerVolume(_settings.speakerVolume);
    await _db.saveSettings(_settings);
    notifyListeners();
  }

  Future<void> setMicVolume(double volume) async {
    _settings = _settings.copyWith(micVolume: volume.clamp(0.0, 1.0));
    await _engine?.setMicVolume(_settings.micVolume);
    await _db.saveSettings(_settings);
    notifyListeners();
  }

  // --- Accounts ---

  Future<void> saveAccount(SipAccount account) async {
    final effective = _accounts.isEmpty ? account.copyWith(isActive: true) : account;
    await _db.upsertAccount(effective);
    _accounts = await _db.loadAccounts();
    if (effective.isActive || _accounts.length == 1) {
      await _engine?.registerAccount(activeAccount);
    }
    notifyListeners();
  }

  Future<void> selectActiveAccount(String accountId) async {
    await _db.setActiveAccount(accountId);
    _accounts = await _db.loadAccounts();
    await _engine?.registerAccount(activeAccount);
    notifyListeners();
  }

  Future<void> deleteAccount(String id) async {
    await _db.deleteAccount(id);
    _accounts = await _db.loadAccounts();
    if (_accounts.isNotEmpty && !_accounts.any((a) => a.isActive)) {
      await _db.setActiveAccount(_accounts.first.id);
      _accounts = await _db.loadAccounts();
    }
    await _engine?.registerAccount(activeAccount);
    notifyListeners();
  }

  Future<void> retryRegistration() async {
    await _engine?.registerAccount(activeAccount);
  }

  // --- Contacts ---

  Future<void> saveContact(Contact contact) async {
    await _db.upsertContact(contact);
    _contacts = await _db.loadContacts();
    notifyListeners();
  }

  Future<void> deleteContact(String id) async {
    await _db.deleteContact(id);
    _contacts = await _db.loadContacts();
    notifyListeners();
  }

  // --- Call log ---

  Future<void> deleteCallLog(String id) async {
    await _db.deleteCallLog(id);
    _callLogs = _callLogs.where((e) => e.id != id).toList();
    notifyListeners();
  }

  Future<void> clearCallLogs() async {
    await _db.clearCallLogs();
    _callLogs = const [];
    notifyListeners();
  }

  // --- Settings ---

  Future<void> updateSettings(AppSettings next) async {
    final engineChanged = next.engineMode != _settings.engineMode;
    final devicesChanged =
        next.audioInputDeviceId != _settings.audioInputDeviceId ||
        next.audioOutputDeviceId != _settings.audioOutputDeviceId ||
        next.audioRingDeviceId != _settings.audioRingDeviceId;

    _settings = next;
    await _db.saveSettings(next);

    if (engineChanged) {
      await _attachEngine(next.engineMode);
    } else {
      await _engine?.updateSettings(next);
      if (devicesChanged) {
        await _engine?.setAudioDevices(
          inputId: next.audioInputDeviceId,
          outputId: next.audioOutputDeviceId,
          ringId: next.audioRingDeviceId,
        );
      }
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _snapshotSub?.cancel();
    _completedCallSub?.cancel();
    _engine?.dispose();
    super.dispose();
  }
}
