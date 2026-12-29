// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'MaterialSIP';

  @override
  String get navDialer => 'Keypad';

  @override
  String get navRecents => 'Recents';

  @override
  String get navContacts => 'Contacts';

  @override
  String get navSettings => 'Settings';

  @override
  String get statusOffline => 'Offline';

  @override
  String get statusRegistering => 'Registering…';

  @override
  String get statusRegistered => 'Online';

  @override
  String get statusError => 'Error';

  @override
  String get statusNoAccount => 'No account';

  @override
  String get demoModeBadge => 'Demo';

  @override
  String get demoModeSubtitle => 'Simulated SIP engine';

  @override
  String get dialPlaceholder => 'Number or SIP URI';

  @override
  String get actionCall => 'Call';

  @override
  String get actionHangup => 'End call';

  @override
  String get actionAnswer => 'Answer';

  @override
  String get actionDecline => 'Decline';

  @override
  String get actionIgnore => 'Ignore';

  @override
  String get actionMute => 'Mute';

  @override
  String get actionUnmute => 'Unmute';

  @override
  String get actionHold => 'Hold';

  @override
  String get actionResume => 'Resume';

  @override
  String get actionTransfer => 'Transfer';

  @override
  String get actionAttendedTransfer => 'Attended transfer';

  @override
  String get actionCompleteTransfer => 'Complete transfer';

  @override
  String get actionBlindTransfer => 'Blind transfer';

  @override
  String get actionConference => 'Conference';

  @override
  String get actionMergeCalls => 'Merge calls';

  @override
  String get actionSplitCall => 'Split';

  @override
  String get actionRecord => 'Record';

  @override
  String get actionStopRecord => 'Stop rec';

  @override
  String get actionKeypad => 'Keypad';

  @override
  String get actionAddCall => 'Add call';

  @override
  String get actionRedial => 'Redial';

  @override
  String get actionBackspace => 'Delete digit';

  @override
  String get actionClear => 'Clear';

  @override
  String get actionSave => 'Save';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get actionDelete => 'Delete';

  @override
  String get actionEdit => 'Edit';

  @override
  String get actionRetry => 'Retry';

  @override
  String get actionClose => 'Close';

  @override
  String get actionAdd => 'Add';

  @override
  String get actionSimulateIncoming => 'Simulate incoming call';

  @override
  String get callStateIncoming => 'Incoming call';

  @override
  String get callStateDialing => 'Calling…';

  @override
  String get callStateRinging => 'Ringing…';

  @override
  String get callStateConnecting => 'Connecting…';

  @override
  String get callStateActive => 'Active';

  @override
  String get callStateHeld => 'On hold';

  @override
  String get callStateEnded => 'Call ended';

  @override
  String get callStateFailed => 'Call failed';

  @override
  String callStateConference(int count) {
    return 'Conference ($count)';
  }

  @override
  String get callRecordingIndicator => 'REC';

  @override
  String callActiveBanner(String peer) {
    return 'Active call · $peer';
  }

  @override
  String get callTransferDialogTitle => 'Transfer call';

  @override
  String get callTransferTargetLabel => 'Target number or SIP URI';

  @override
  String get callTransferTypeBlind => 'Blind';

  @override
  String get callTransferTypeAttended => 'Attended';

  @override
  String get callTransferActiveLine => 'Transfer to active/held call';

  @override
  String get callAddParticipantTitle => 'Add call / Conference';

  @override
  String get callAudioQuickControls => 'Audio levels';

  @override
  String get audioSpeaker => 'Speaker';

  @override
  String get audioMicrophone => 'Microphone';

  @override
  String get audioRingDevice => 'Ringer device';

  @override
  String get audioOutputDevice => 'Output device';

  @override
  String get audioInputDevice => 'Input device';

  @override
  String get audioMicBoost => 'Microphone gain';

  @override
  String get recentsTitle => 'Recents';

  @override
  String get recentsSearchHint => 'Search calls';

  @override
  String get recentsFilterAll => 'All';

  @override
  String get recentsFilterMissed => 'Missed';

  @override
  String get recentsFilterIncoming => 'Incoming';

  @override
  String get recentsFilterOutgoing => 'Outgoing';

  @override
  String get recentsEmptyTitle => 'No recent calls';

  @override
  String get recentsEmptySubtitle =>
      'Your call history will appear here once you make or receive a call.';

  @override
  String get recentsClearAll => 'Clear history';

  @override
  String get recentsClearConfirmTitle => 'Clear call history?';

  @override
  String get recentsClearConfirmBody =>
      'All local call log entries will be permanently deleted.';

  @override
  String get recentsDetailTitle => 'Call details';

  @override
  String get recentsDirectionIncoming => 'Incoming';

  @override
  String get recentsDirectionOutgoing => 'Outgoing';

  @override
  String get recentsDirectionMissed => 'Missed';

  @override
  String get recentsDuration => 'Duration';

  @override
  String get recentsTimestamp => 'Time';

  @override
  String get recentsSipInfo => 'SIP status';

  @override
  String get recentsAddToContacts => 'Save to contacts';

  @override
  String get contactsTitle => 'Contacts';

  @override
  String get contactsSearchHint => 'Search contacts';

  @override
  String get contactsAdd => 'New contact';

  @override
  String get contactsEdit => 'Edit contact';

  @override
  String get contactsEmptyTitle => 'No contacts yet';

  @override
  String get contactsEmptySubtitle =>
      'Add people or SIP extensions for one-click calling.';

  @override
  String get contactsNameLabel => 'Display name';

  @override
  String get contactsNumberLabel => 'Phone number or SIP URI';

  @override
  String get contactsNotesLabel => 'Notes';

  @override
  String get contactsFavorite => 'Favorite';

  @override
  String get contactsDeleteConfirmTitle => 'Delete contact?';

  @override
  String contactsDeleteConfirmBody(String name) {
    return 'Remove $name from your contacts?';
  }

  @override
  String get accountsTitle => 'SIP Accounts';

  @override
  String get accountsAdd => 'Add account';

  @override
  String get accountsEdit => 'Edit account';

  @override
  String get accountsEmptyTitle => 'No SIP account configured';

  @override
  String get accountsEmptySubtitle =>
      'Add a SIP account to make real calls, or turn on Demo mode to try the interface.';

  @override
  String get accountsSwitchToDemo => 'Try Demo mode';

  @override
  String get accountsActive => 'Active';

  @override
  String get accountsLabel => 'Account label';

  @override
  String get accountsServer => 'SIP server';

  @override
  String get accountsProxy => 'SIP proxy (optional)';

  @override
  String get accountsDomain => 'Domain';

  @override
  String get accountsUsername => 'Username';

  @override
  String get accountsAuthId => 'Auth ID (optional)';

  @override
  String get accountsPassword => 'Password';

  @override
  String get accountsDisplayName => 'Display name';

  @override
  String get accountsAdvancedSection => 'Advanced SIP settings';

  @override
  String get accountsTransport => 'Transport';

  @override
  String get accountsSrtp => 'Media encryption (SRTP)';

  @override
  String get accountsSrtpDisabled => 'Disabled';

  @override
  String get accountsSrtpOptional => 'Optional';

  @override
  String get accountsSrtpMandatory => 'Mandatory';

  @override
  String get accountsIce => 'Enable ICE';

  @override
  String get accountsPublish => 'Publish presence';

  @override
  String get accountsAllowRewrite => 'Allow IP rewrite';

  @override
  String get accountsDisableSessionTimer => 'Disable session timers';

  @override
  String get accountsDialingPrefix => 'Dialing prefix';

  @override
  String get accountsDialPlan => 'Dial plan';

  @override
  String get accountsVoicemail => 'Voicemail number';

  @override
  String get accountsRegisterRefresh => 'Register refresh (sec)';

  @override
  String get accountsKeepAlive => 'Keep-alive (sec)';

  @override
  String get accountsDeleteConfirmTitle => 'Delete account?';

  @override
  String accountsDeleteConfirmBody(String label) {
    return 'Remove account $label?';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsSectionAccounts => 'Accounts';

  @override
  String get settingsSectionEngine => 'Telephony engine';

  @override
  String get settingsSectionAppearance => 'Appearance & Material You';

  @override
  String get settingsSectionAudio => 'Audio & Codecs';

  @override
  String get settingsSectionRecording => 'Call recording';

  @override
  String get settingsSectionNetwork => 'Network & SIP';

  @override
  String get settingsSectionBehavior => 'Window & Tray';

  @override
  String get settingsEngineMode => 'SIP backend';

  @override
  String get settingsEnginePjsip => 'PJSIP (Native)';

  @override
  String get settingsEngineDemo => 'Demo Simulator';

  @override
  String get settingsEnginePjsipMissing =>
      'Native PJSIP library is not available in this build — rebuild native core or switch to Demo mode.';

  @override
  String get settingsThemeMode => 'Theme';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsColorSource => 'Color source';

  @override
  String get settingsUseWindowsAccent => 'Use Windows accent color';

  @override
  String get settingsColorVariant => 'Material You style';

  @override
  String get settingsVariantExpressive => 'Expressive';

  @override
  String get settingsVariantVibrant => 'Vibrant';

  @override
  String get settingsVariantTonal => 'Tonal';

  @override
  String get settingsVariantFidelity => 'Fidelity';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'System default';

  @override
  String get settingsLanguageRu => 'Русский';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageLv => 'Latviešu';

  @override
  String get settingsCodecs => 'Audio codecs';

  @override
  String get settingsVad => 'Voice Activity Detection (VAD)';

  @override
  String get settingsEc => 'Echo Cancellation (EC)';

  @override
  String get settingsRecordingFormat => 'Recording format';

  @override
  String get settingsRecordingFolder => 'Recordings folder';

  @override
  String get settingsAutoRecording => 'Record calls automatically';

  @override
  String get settingsStunServer => 'STUN server';

  @override
  String get settingsEnableStun => 'Enable STUN';

  @override
  String get settingsMinimizeToTray => 'Minimize to tray on close';

  @override
  String get settingsAlwaysOnTop => 'Keep window always on top';

  @override
  String get settingsIncomingPopup =>
      'Show separate popup window for incoming calls';

  @override
  String get settingsValidationRequired => 'This field is required';

  @override
  String get trayShow => 'Open MaterialSIP';

  @override
  String get traySimulateIncoming => 'Simulate incoming call';

  @override
  String get trayExit => 'Quit';

  @override
  String get demoPanelTitle => 'Demo simulator';

  @override
  String get demoIncomingCall => 'Trigger incoming';

  @override
  String get demoTriggerRegError => 'Simulate reg error';

  @override
  String get demoRestoreOnline => 'Restore online';

  @override
  String get snackbarSaved => 'Saved';

  @override
  String get snackbarDeleted => 'Deleted';

  @override
  String get snackbarRecordingStarted => 'Recording started';

  @override
  String snackbarRecordingSaved(String path) {
    return 'Recording saved to $path';
  }

  @override
  String get snackbarTransferInitiated => 'Transfer initiated';

  @override
  String get snackbarConferenceMerged => 'Calls merged into conference';

  @override
  String get linesTitle => 'Active lines';

  @override
  String get lineUnknown => 'Unknown caller';
}
