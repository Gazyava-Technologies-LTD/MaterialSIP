import 'package:material_ui/material_ui.dart';

enum SipTransport { udp, tcp, tls }

enum SrtpMode { disabled, optional, mandatory }

enum RegistrationStatus {
  noAccount,
  offline,
  registering,
  registered,
  error,
}

enum CallDirection { incoming, outgoing, missed }

enum CallState {
  incoming,
  dialing,
  ringing,
  connecting,
  active,
  held,
  ended,
  failed,
}

enum ContactPresence { unknown, online, busy, away, offline }

enum SipEngineMode { pjsip, demo }

enum RecordingFormat { wav, mp3 }

@immutable
class SipAccount {
  const SipAccount({
    required this.id,
    required this.label,
    required this.server,
    required this.domain,
    required this.username,
    required this.password,
    this.proxy = '',
    this.authId = '',
    this.displayName = '',
    this.transport = SipTransport.udp,
    this.srtp = SrtpMode.disabled,
    this.ice = false,
    this.publishPresence = false,
    this.allowRewrite = true,
    this.disableSessionTimer = false,
    this.dialingPrefix = '',
    this.dialPlan = '',
    this.voicemailNumber = '',
    this.registerRefreshSec = 300,
    this.keepAliveSec = 15,
    this.isActive = false,
  });

  final String id;
  final String label;
  final String server;
  final String proxy;
  final String domain;
  final String username;
  final String authId;
  final String password;
  final String displayName;
  final SipTransport transport;
  final SrtpMode srtp;
  final bool ice;
  final bool publishPresence;
  final bool allowRewrite;
  final bool disableSessionTimer;
  final String dialingPrefix;
  final String dialPlan;
  final String voicemailNumber;
  final int registerRefreshSec;
  final int keepAliveSec;
  final bool isActive;

  String get effectiveDomain => domain.trim().isNotEmpty ? domain.trim() : server.trim();

  String get sipUri => 'sip:$username@$effectiveDomain';

  String get title => label.trim().isNotEmpty ? label.trim() : '$username@$effectiveDomain';

  SipAccount copyWith({
    String? id,
    String? label,
    String? server,
    String? proxy,
    String? domain,
    String? username,
    String? authId,
    String? password,
    String? displayName,
    SipTransport? transport,
    SrtpMode? srtp,
    bool? ice,
    bool? publishPresence,
    bool? allowRewrite,
    bool? disableSessionTimer,
    String? dialingPrefix,
    String? dialPlan,
    String? voicemailNumber,
    int? registerRefreshSec,
    int? keepAliveSec,
    bool? isActive,
  }) {
    return SipAccount(
      id: id ?? this.id,
      label: label ?? this.label,
      server: server ?? this.server,
      proxy: proxy ?? this.proxy,
      domain: domain ?? this.domain,
      username: username ?? this.username,
      authId: authId ?? this.authId,
      password: password ?? this.password,
      displayName: displayName ?? this.displayName,
      transport: transport ?? this.transport,
      srtp: srtp ?? this.srtp,
      ice: ice ?? this.ice,
      publishPresence: publishPresence ?? this.publishPresence,
      allowRewrite: allowRewrite ?? this.allowRewrite,
      disableSessionTimer: disableSessionTimer ?? this.disableSessionTimer,
      dialingPrefix: dialingPrefix ?? this.dialingPrefix,
      dialPlan: dialPlan ?? this.dialPlan,
      voicemailNumber: voicemailNumber ?? this.voicemailNumber,
      registerRefreshSec: registerRefreshSec ?? this.registerRefreshSec,
      keepAliveSec: keepAliveSec ?? this.keepAliveSec,
      isActive: isActive ?? this.isActive,
    );
  }
}

@immutable
class CallSession {
  const CallSession({
    required this.callId,
    required this.accountId,
    required this.remoteNumber,
    required this.remoteName,
    required this.direction,
    required this.state,
    required this.startedAt,
    this.connectedAt,
    this.isMuted = false,
    this.isHeld = false,
    this.isInConference = false,
    this.isRecording = false,
    this.recordingPath,
    this.sipStatusCode = 0,
    this.sipStatusText = '',
    this.codec = 'opus/16000',
  });

  final String callId;
  final String accountId;
  final String remoteNumber;
  final String remoteName;
  final CallDirection direction;
  final CallState state;
  final DateTime startedAt;
  final DateTime? connectedAt;
  final bool isMuted;
  final bool isHeld;
  final bool isInConference;
  final bool isRecording;
  final String? recordingPath;
  final int sipStatusCode;
  final String sipStatusText;
  final String codec;

  String get displayTitle =>
      remoteName.trim().isNotEmpty ? remoteName.trim() : remoteNumber;

  bool get isLive =>
      state == CallState.incoming ||
      state == CallState.dialing ||
      state == CallState.ringing ||
      state == CallState.connecting ||
      state == CallState.active ||
      state == CallState.held;

  bool get isConnected =>
      state == CallState.active || state == CallState.held;

  Duration durationAt(DateTime now) {
    final anchor = connectedAt;
    if (anchor == null) {
      return Duration.zero;
    }
    final diff = now.difference(anchor);
    return diff.isNegative ? Duration.zero : diff;
  }

  CallSession copyWith({
    String? callId,
    String? accountId,
    String? remoteNumber,
    String? remoteName,
    CallDirection? direction,
    CallState? state,
    DateTime? startedAt,
    DateTime? connectedAt,
    bool? isMuted,
    bool? isHeld,
    bool? isInConference,
    bool? isRecording,
    String? recordingPath,
    bool clearRecordingPath = false,
    int? sipStatusCode,
    String? sipStatusText,
    String? codec,
  }) {
    return CallSession(
      callId: callId ?? this.callId,
      accountId: accountId ?? this.accountId,
      remoteNumber: remoteNumber ?? this.remoteNumber,
      remoteName: remoteName ?? this.remoteName,
      direction: direction ?? this.direction,
      state: state ?? this.state,
      startedAt: startedAt ?? this.startedAt,
      connectedAt: connectedAt ?? this.connectedAt,
      isMuted: isMuted ?? this.isMuted,
      isHeld: isHeld ?? this.isHeld,
      isInConference: isInConference ?? this.isInConference,
      isRecording: isRecording ?? this.isRecording,
      recordingPath:
          clearRecordingPath ? null : (recordingPath ?? this.recordingPath),
      sipStatusCode: sipStatusCode ?? this.sipStatusCode,
      sipStatusText: sipStatusText ?? this.sipStatusText,
      codec: codec ?? this.codec,
    );
  }
}

@immutable
class CallLogEntry {
  const CallLogEntry({
    required this.id,
    required this.callId,
    required this.number,
    required this.name,
    required this.direction,
    required this.timestamp,
    required this.durationSeconds,
    this.sipInfo = '',
    this.accountLabel = '',
  });

  final String id;
  final String callId;
  final String number;
  final String name;
  final CallDirection direction;
  final DateTime timestamp;
  final int durationSeconds;
  final String sipInfo;
  final String accountLabel;

  String get displayTitle => name.trim().isNotEmpty ? name.trim() : number;
}

@immutable
class Contact {
  const Contact({
    required this.id,
    required this.name,
    required this.number,
    this.notes = '',
    this.isFavorite = false,
    this.presence = ContactPresence.unknown,
  });

  final String id;
  final String name;
  final String number;
  final String notes;
  final bool isFavorite;
  final ContactPresence presence;

  Contact copyWith({
    String? id,
    String? name,
    String? number,
    String? notes,
    bool? isFavorite,
    ContactPresence? presence,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      number: number ?? this.number,
      notes: notes ?? this.notes,
      isFavorite: isFavorite ?? this.isFavorite,
      presence: presence ?? this.presence,
    );
  }
}

@immutable
class AudioDevice {
  const AudioDevice({
    required this.id,
    required this.name,
    required this.isInput,
    required this.isOutput,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final bool isInput;
  final bool isOutput;
  final bool isDefault;
}

@immutable
class AppSettings {
  const AppSettings({
    this.engineMode = SipEngineMode.demo,
    this.themeMode = ThemeMode.system,
    this.useWindowsAccent = true,
    this.manualSeedColorValue = 0xFF1A73E8,
    this.colorVariant = DynamicSchemeVariant.expressive,
    this.localeCode,
    this.audioInputDeviceId = 'default',
    this.audioOutputDeviceId = 'default',
    this.audioRingDeviceId = 'default',
    this.speakerVolume = 0.85,
    this.micVolume = 0.85,
    this.micBoost = false,
    this.enabledCodecs = const [
      'opus/16000/1',
      'PCMA/8000/1',
      'PCMU/8000/1',
      'G722/16000/1',
    ],
    this.vadEnabled = false,
    this.ecEnabled = true,
    this.recordingFormat = RecordingFormat.wav,
    this.recordingFolder = '',
    this.autoRecording = false,
    this.enableStun = false,
    this.stunServer = 'stun.l.google.com:19302',
    this.minimizeToTray = true,
    this.alwaysOnTop = false,
    this.incomingPopupEnabled = true,
  });

  final SipEngineMode engineMode;
  final ThemeMode themeMode;
  final bool useWindowsAccent;
  final int manualSeedColorValue;
  final DynamicSchemeVariant colorVariant;
  final String? localeCode;
  final String audioInputDeviceId;
  final String audioOutputDeviceId;
  final String audioRingDeviceId;
  final double speakerVolume;
  final double micVolume;
  final bool micBoost;
  final List<String> enabledCodecs;
  final bool vadEnabled;
  final bool ecEnabled;
  final RecordingFormat recordingFormat;
  final String recordingFolder;
  final bool autoRecording;
  final bool enableStun;
  final String stunServer;
  final bool minimizeToTray;
  final bool alwaysOnTop;
  final bool incomingPopupEnabled;

  Color get manualSeedColor => Color(manualSeedColorValue);

  Locale? get locale =>
      (localeCode == null || localeCode!.isEmpty) ? null : Locale(localeCode!);

  AppSettings copyWith({
    SipEngineMode? engineMode,
    ThemeMode? themeMode,
    bool? useWindowsAccent,
    int? manualSeedColorValue,
    DynamicSchemeVariant? colorVariant,
    String? localeCode,
    bool clearLocaleCode = false,
    String? audioInputDeviceId,
    String? audioOutputDeviceId,
    String? audioRingDeviceId,
    double? speakerVolume,
    double? micVolume,
    bool? micBoost,
    List<String>? enabledCodecs,
    bool? vadEnabled,
    bool? ecEnabled,
    RecordingFormat? recordingFormat,
    String? recordingFolder,
    bool? autoRecording,
    bool? enableStun,
    String? stunServer,
    bool? minimizeToTray,
    bool? alwaysOnTop,
    bool? incomingPopupEnabled,
  }) {
    return AppSettings(
      engineMode: engineMode ?? this.engineMode,
      themeMode: themeMode ?? this.themeMode,
      useWindowsAccent: useWindowsAccent ?? this.useWindowsAccent,
      manualSeedColorValue: manualSeedColorValue ?? this.manualSeedColorValue,
      colorVariant: colorVariant ?? this.colorVariant,
      localeCode: clearLocaleCode ? null : (localeCode ?? this.localeCode),
      audioInputDeviceId: audioInputDeviceId ?? this.audioInputDeviceId,
      audioOutputDeviceId: audioOutputDeviceId ?? this.audioOutputDeviceId,
      audioRingDeviceId: audioRingDeviceId ?? this.audioRingDeviceId,
      speakerVolume: speakerVolume ?? this.speakerVolume,
      micVolume: micVolume ?? this.micVolume,
      micBoost: micBoost ?? this.micBoost,
      enabledCodecs: enabledCodecs ?? this.enabledCodecs,
      vadEnabled: vadEnabled ?? this.vadEnabled,
      ecEnabled: ecEnabled ?? this.ecEnabled,
      recordingFormat: recordingFormat ?? this.recordingFormat,
      recordingFolder: recordingFolder ?? this.recordingFolder,
      autoRecording: autoRecording ?? this.autoRecording,
      enableStun: enableStun ?? this.enableStun,
      stunServer: stunServer ?? this.stunServer,
      minimizeToTray: minimizeToTray ?? this.minimizeToTray,
      alwaysOnTop: alwaysOnTop ?? this.alwaysOnTop,
      incomingPopupEnabled: incomingPopupEnabled ?? this.incomingPopupEnabled,
    );
  }

  Map<String, Object?> toJson() => {
    'engineMode': engineMode.name,
    'themeMode': themeMode.name,
    'useWindowsAccent': useWindowsAccent,
    'manualSeedColorValue': manualSeedColorValue,
    'colorVariant': colorVariant.name,
    'localeCode': localeCode,
    'audioInputDeviceId': audioInputDeviceId,
    'audioOutputDeviceId': audioOutputDeviceId,
    'audioRingDeviceId': audioRingDeviceId,
    'speakerVolume': speakerVolume,
    'micVolume': micVolume,
    'micBoost': micBoost,
    'enabledCodecs': enabledCodecs,
    'vadEnabled': vadEnabled,
    'ecEnabled': ecEnabled,
    'recordingFormat': recordingFormat.name,
    'recordingFolder': recordingFolder,
    'autoRecording': autoRecording,
    'enableStun': enableStun,
    'stunServer': stunServer,
    'minimizeToTray': minimizeToTray,
    'alwaysOnTop': alwaysOnTop,
    'incomingPopupEnabled': incomingPopupEnabled,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    return AppSettings(
      engineMode: SipEngineMode.values.firstWhere(
        (e) => e.name == json['engineMode'],
        orElse: () => SipEngineMode.demo,
      ),
      themeMode: ThemeMode.values.firstWhere(
        (e) => e.name == json['themeMode'],
        orElse: () => ThemeMode.system,
      ),
      useWindowsAccent: (json['useWindowsAccent'] as bool?) ?? true,
      manualSeedColorValue:
          (json['manualSeedColorValue'] as int?) ?? 0xFF1A73E8,
      colorVariant: DynamicSchemeVariant.values.firstWhere(
        (e) => e.name == json['colorVariant'],
        orElse: () => DynamicSchemeVariant.expressive,
      ),
      localeCode: json['localeCode'] as String?,
      audioInputDeviceId: (json['audioInputDeviceId'] as String?) ?? 'default',
      audioOutputDeviceId:
          (json['audioOutputDeviceId'] as String?) ?? 'default',
      audioRingDeviceId: (json['audioRingDeviceId'] as String?) ?? 'default',
      speakerVolume: ((json['speakerVolume'] as num?) ?? 0.85).toDouble(),
      micVolume: ((json['micVolume'] as num?) ?? 0.85).toDouble(),
      micBoost: (json['micBoost'] as bool?) ?? false,
      enabledCodecs: (json['enabledCodecs'] as List<Object?>?)
              ?.whereType<String>()
              .toList() ??
          const [
            'opus/16000/1',
            'PCMA/8000/1',
            'PCMU/8000/1',
            'G722/16000/1',
          ],
      vadEnabled: (json['vadEnabled'] as bool?) ?? false,
      ecEnabled: (json['ecEnabled'] as bool?) ?? true,
      recordingFormat: RecordingFormat.values.firstWhere(
        (e) => e.name == json['recordingFormat'],
        orElse: () => RecordingFormat.wav,
      ),
      recordingFolder: (json['recordingFolder'] as String?) ?? '',
      autoRecording: (json['autoRecording'] as bool?) ?? false,
      enableStun: (json['enableStun'] as bool?) ?? false,
      stunServer:
          (json['stunServer'] as String?) ?? 'stun.l.google.com:19302',
      minimizeToTray: (json['minimizeToTray'] as bool?) ?? true,
      alwaysOnTop: (json['alwaysOnTop'] as bool?) ?? false,
      incomingPopupEnabled: (json['incomingPopupEnabled'] as bool?) ?? true,
    );
  }
}
