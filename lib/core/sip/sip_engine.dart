import 'package:material_ui/material_ui.dart';

import '../models/sip_models.dart';

@immutable
class SipSnapshot {
  const SipSnapshot({
    this.registrationStatus = RegistrationStatus.noAccount,
    this.registrationCode = 0,
    this.registrationMessage = '',
    this.activeAccount,
    this.calls = const [],
    this.audioDevices = const [],
    this.speakerVolume = 0.85,
    this.micVolume = 0.85,
    this.inputLevel = 0.0,
    this.outputLevel = 0.0,
    this.isDemoMode = false,
    this.engineError,
  });

  final RegistrationStatus registrationStatus;
  final int registrationCode;
  final String registrationMessage;
  final SipAccount? activeAccount;
  final List<CallSession> calls;
  final List<AudioDevice> audioDevices;
  final double speakerVolume;
  final double micVolume;
  final double inputLevel;
  final double outputLevel;
  final bool isDemoMode;
  final String? engineError;

  List<CallSession> get liveCalls =>
      calls.where((c) => c.isLive).toList(growable: false);

  CallSession? get incomingCall {
    for (final call in calls) {
      if (call.state == CallState.incoming) {
        return call;
      }
    }
    return null;
  }

  CallSession? get primaryCall {
    for (final call in calls) {
      if (call.state == CallState.active) {
        return call;
      }
    }
    for (final call in calls) {
      if (call.isLive && call.state != CallState.incoming) {
        return call;
      }
    }
    return incomingCall;
  }

  List<CallSession> get conferenceCalls =>
      calls.where((c) => c.isLive && c.isInConference).toList(growable: false);

  bool get hasConference => conferenceCalls.length >= 2;

  SipSnapshot copyWith({
    RegistrationStatus? registrationStatus,
    int? registrationCode,
    String? registrationMessage,
    SipAccount? activeAccount,
    bool clearActiveAccount = false,
    List<CallSession>? calls,
    List<AudioDevice>? audioDevices,
    double? speakerVolume,
    double? micVolume,
    double? inputLevel,
    double? outputLevel,
    bool? isDemoMode,
    String? engineError,
    bool clearEngineError = false,
  }) {
    return SipSnapshot(
      registrationStatus: registrationStatus ?? this.registrationStatus,
      registrationCode: registrationCode ?? this.registrationCode,
      registrationMessage: registrationMessage ?? this.registrationMessage,
      activeAccount:
          clearActiveAccount ? null : (activeAccount ?? this.activeAccount),
      calls: calls ?? this.calls,
      audioDevices: audioDevices ?? this.audioDevices,
      speakerVolume: speakerVolume ?? this.speakerVolume,
      micVolume: micVolume ?? this.micVolume,
      inputLevel: inputLevel ?? this.inputLevel,
      outputLevel: outputLevel ?? this.outputLevel,
      isDemoMode: isDemoMode ?? this.isDemoMode,
      engineError: clearEngineError ? null : (engineError ?? this.engineError),
    );
  }
}

/// Unified telephony contract implemented by both [PjsipFfiEngine] and [DemoSipEngine].
abstract class SipEngine {
  SipSnapshot get currentSnapshot;

  Stream<SipSnapshot> get snapshots;

  Stream<CallLogEntry> get completedCalls;

  Future<void> initialize(AppSettings settings);

  Future<void> updateSettings(AppSettings settings);

  Future<void> registerAccount(SipAccount? account);

  Future<void> unregister();

  Future<String?> makeCall(String destination, {String? displayName});

  Future<void> answerCall(String callId);

  Future<void> declineCall(String callId);

  Future<void> hangupCall(String callId);

  Future<void> hangupAll();

  Future<void> toggleMute(String callId);

  Future<void> toggleHold(String callId);

  Future<void> sendDtmf(String callId, String digits);

  Future<void> blindTransfer(String callId, String destination);

  Future<void> attendedTransfer(String sourceCallId, String targetCallId);

  Future<void> mergeConference();

  Future<void> splitFromConference(String callId);

  Future<String?> startRecording(
    String callId,
    String folderPath,
    RecordingFormat format,
  );

  Future<String?> stopRecording(String callId);

  Future<void> setSpeakerVolume(double value);

  Future<void> setMicVolume(double value);

  Future<void> setAudioDevices({
    String? inputId,
    String? outputId,
    String? ringId,
  });

  Future<List<AudioDevice>> refreshAudioDevices();

  Future<void> dispose();
}
