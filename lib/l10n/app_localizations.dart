import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_lv.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('lv'),
    Locale('ru'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'MaterialSIP'**
  String get appTitle;

  /// No description provided for @navDialer.
  ///
  /// In en, this message translates to:
  /// **'Keypad'**
  String get navDialer;

  /// No description provided for @navRecents.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get navRecents;

  /// No description provided for @navContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get navContacts;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @statusOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get statusOffline;

  /// No description provided for @statusRegistering.
  ///
  /// In en, this message translates to:
  /// **'Registering…'**
  String get statusRegistering;

  /// No description provided for @statusRegistered.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get statusRegistered;

  /// No description provided for @statusError.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get statusError;

  /// No description provided for @statusNoAccount.
  ///
  /// In en, this message translates to:
  /// **'No account'**
  String get statusNoAccount;

  /// No description provided for @demoModeBadge.
  ///
  /// In en, this message translates to:
  /// **'Demo'**
  String get demoModeBadge;

  /// No description provided for @demoModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Simulated SIP engine'**
  String get demoModeSubtitle;

  /// No description provided for @dialPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Number or SIP URI'**
  String get dialPlaceholder;

  /// No description provided for @actionCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get actionCall;

  /// No description provided for @actionHangup.
  ///
  /// In en, this message translates to:
  /// **'End call'**
  String get actionHangup;

  /// No description provided for @actionAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get actionAnswer;

  /// No description provided for @actionDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get actionDecline;

  /// No description provided for @actionIgnore.
  ///
  /// In en, this message translates to:
  /// **'Ignore'**
  String get actionIgnore;

  /// No description provided for @actionMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get actionMute;

  /// No description provided for @actionUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get actionUnmute;

  /// No description provided for @actionHold.
  ///
  /// In en, this message translates to:
  /// **'Hold'**
  String get actionHold;

  /// No description provided for @actionResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get actionResume;

  /// No description provided for @actionTransfer.
  ///
  /// In en, this message translates to:
  /// **'Transfer'**
  String get actionTransfer;

  /// No description provided for @actionAttendedTransfer.
  ///
  /// In en, this message translates to:
  /// **'Attended transfer'**
  String get actionAttendedTransfer;

  /// No description provided for @actionCompleteTransfer.
  ///
  /// In en, this message translates to:
  /// **'Complete transfer'**
  String get actionCompleteTransfer;

  /// No description provided for @actionBlindTransfer.
  ///
  /// In en, this message translates to:
  /// **'Blind transfer'**
  String get actionBlindTransfer;

  /// No description provided for @actionConference.
  ///
  /// In en, this message translates to:
  /// **'Conference'**
  String get actionConference;

  /// No description provided for @actionMergeCalls.
  ///
  /// In en, this message translates to:
  /// **'Merge calls'**
  String get actionMergeCalls;

  /// No description provided for @actionSplitCall.
  ///
  /// In en, this message translates to:
  /// **'Split'**
  String get actionSplitCall;

  /// No description provided for @actionRecord.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get actionRecord;

  /// No description provided for @actionStopRecord.
  ///
  /// In en, this message translates to:
  /// **'Stop rec'**
  String get actionStopRecord;

  /// No description provided for @actionKeypad.
  ///
  /// In en, this message translates to:
  /// **'Keypad'**
  String get actionKeypad;

  /// No description provided for @actionAddCall.
  ///
  /// In en, this message translates to:
  /// **'Add call'**
  String get actionAddCall;

  /// No description provided for @actionRedial.
  ///
  /// In en, this message translates to:
  /// **'Redial'**
  String get actionRedial;

  /// No description provided for @actionBackspace.
  ///
  /// In en, this message translates to:
  /// **'Delete digit'**
  String get actionBackspace;

  /// No description provided for @actionClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get actionClear;

  /// No description provided for @actionSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get actionSave;

  /// No description provided for @actionCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get actionCancel;

  /// No description provided for @actionDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get actionDelete;

  /// No description provided for @actionEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get actionEdit;

  /// No description provided for @actionRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get actionRetry;

  /// No description provided for @actionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get actionClose;

  /// No description provided for @actionAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get actionAdd;

  /// No description provided for @actionSimulateIncoming.
  ///
  /// In en, this message translates to:
  /// **'Simulate incoming call'**
  String get actionSimulateIncoming;

  /// No description provided for @callStateIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get callStateIncoming;

  /// No description provided for @callStateDialing.
  ///
  /// In en, this message translates to:
  /// **'Calling…'**
  String get callStateDialing;

  /// No description provided for @callStateRinging.
  ///
  /// In en, this message translates to:
  /// **'Ringing…'**
  String get callStateRinging;

  /// No description provided for @callStateConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get callStateConnecting;

  /// No description provided for @callStateActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get callStateActive;

  /// No description provided for @callStateHeld.
  ///
  /// In en, this message translates to:
  /// **'On hold'**
  String get callStateHeld;

  /// No description provided for @callStateEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callStateEnded;

  /// No description provided for @callStateFailed.
  ///
  /// In en, this message translates to:
  /// **'Call failed'**
  String get callStateFailed;

  /// No description provided for @callStateConference.
  ///
  /// In en, this message translates to:
  /// **'Conference ({count})'**
  String callStateConference(int count);

  /// No description provided for @callRecordingIndicator.
  ///
  /// In en, this message translates to:
  /// **'REC'**
  String get callRecordingIndicator;

  /// No description provided for @callActiveBanner.
  ///
  /// In en, this message translates to:
  /// **'Active call · {peer}'**
  String callActiveBanner(String peer);

  /// No description provided for @callTransferDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Transfer call'**
  String get callTransferDialogTitle;

  /// No description provided for @callTransferTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target number or SIP URI'**
  String get callTransferTargetLabel;

  /// No description provided for @callTransferTypeBlind.
  ///
  /// In en, this message translates to:
  /// **'Blind'**
  String get callTransferTypeBlind;

  /// No description provided for @callTransferTypeAttended.
  ///
  /// In en, this message translates to:
  /// **'Attended'**
  String get callTransferTypeAttended;

  /// No description provided for @callTransferActiveLine.
  ///
  /// In en, this message translates to:
  /// **'Transfer to active/held call'**
  String get callTransferActiveLine;

  /// No description provided for @callAddParticipantTitle.
  ///
  /// In en, this message translates to:
  /// **'Add call / Conference'**
  String get callAddParticipantTitle;

  /// No description provided for @callAudioQuickControls.
  ///
  /// In en, this message translates to:
  /// **'Audio levels'**
  String get callAudioQuickControls;

  /// No description provided for @audioSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get audioSpeaker;

  /// No description provided for @audioMicrophone.
  ///
  /// In en, this message translates to:
  /// **'Microphone'**
  String get audioMicrophone;

  /// No description provided for @audioRingDevice.
  ///
  /// In en, this message translates to:
  /// **'Ringer device'**
  String get audioRingDevice;

  /// No description provided for @audioOutputDevice.
  ///
  /// In en, this message translates to:
  /// **'Output device'**
  String get audioOutputDevice;

  /// No description provided for @audioInputDevice.
  ///
  /// In en, this message translates to:
  /// **'Input device'**
  String get audioInputDevice;

  /// No description provided for @audioMicBoost.
  ///
  /// In en, this message translates to:
  /// **'Microphone gain'**
  String get audioMicBoost;

  /// No description provided for @recentsTitle.
  ///
  /// In en, this message translates to:
  /// **'Recents'**
  String get recentsTitle;

  /// No description provided for @recentsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search calls'**
  String get recentsSearchHint;

  /// No description provided for @recentsFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get recentsFilterAll;

  /// No description provided for @recentsFilterMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get recentsFilterMissed;

  /// No description provided for @recentsFilterIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get recentsFilterIncoming;

  /// No description provided for @recentsFilterOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get recentsFilterOutgoing;

  /// No description provided for @recentsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recent calls'**
  String get recentsEmptyTitle;

  /// No description provided for @recentsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your call history will appear here once you make or receive a call.'**
  String get recentsEmptySubtitle;

  /// No description provided for @recentsClearAll.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get recentsClearAll;

  /// No description provided for @recentsClearConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear call history?'**
  String get recentsClearConfirmTitle;

  /// No description provided for @recentsClearConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'All local call log entries will be permanently deleted.'**
  String get recentsClearConfirmBody;

  /// No description provided for @recentsDetailTitle.
  ///
  /// In en, this message translates to:
  /// **'Call details'**
  String get recentsDetailTitle;

  /// No description provided for @recentsDirectionIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming'**
  String get recentsDirectionIncoming;

  /// No description provided for @recentsDirectionOutgoing.
  ///
  /// In en, this message translates to:
  /// **'Outgoing'**
  String get recentsDirectionOutgoing;

  /// No description provided for @recentsDirectionMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get recentsDirectionMissed;

  /// No description provided for @recentsDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get recentsDuration;

  /// No description provided for @recentsTimestamp.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get recentsTimestamp;

  /// No description provided for @recentsSipInfo.
  ///
  /// In en, this message translates to:
  /// **'SIP status'**
  String get recentsSipInfo;

  /// No description provided for @recentsAddToContacts.
  ///
  /// In en, this message translates to:
  /// **'Save to contacts'**
  String get recentsAddToContacts;

  /// No description provided for @contactsTitle.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contactsTitle;

  /// No description provided for @contactsSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search contacts'**
  String get contactsSearchHint;

  /// No description provided for @contactsAdd.
  ///
  /// In en, this message translates to:
  /// **'New contact'**
  String get contactsAdd;

  /// No description provided for @contactsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit contact'**
  String get contactsEdit;

  /// No description provided for @contactsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No contacts yet'**
  String get contactsEmptyTitle;

  /// No description provided for @contactsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add people or SIP extensions for one-click calling.'**
  String get contactsEmptySubtitle;

  /// No description provided for @contactsNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get contactsNameLabel;

  /// No description provided for @contactsNumberLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number or SIP URI'**
  String get contactsNumberLabel;

  /// No description provided for @contactsNotesLabel.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get contactsNotesLabel;

  /// No description provided for @contactsFavorite.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get contactsFavorite;

  /// No description provided for @contactsDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete contact?'**
  String get contactsDeleteConfirmTitle;

  /// No description provided for @contactsDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Remove {name} from your contacts?'**
  String contactsDeleteConfirmBody(String name);

  /// No description provided for @accountsTitle.
  ///
  /// In en, this message translates to:
  /// **'SIP Accounts'**
  String get accountsTitle;

  /// No description provided for @accountsAdd.
  ///
  /// In en, this message translates to:
  /// **'Add account'**
  String get accountsAdd;

  /// No description provided for @accountsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit account'**
  String get accountsEdit;

  /// No description provided for @accountsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No SIP account configured'**
  String get accountsEmptyTitle;

  /// No description provided for @accountsEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Add a SIP account to make real calls, or turn on Demo mode to try the interface.'**
  String get accountsEmptySubtitle;

  /// No description provided for @accountsSwitchToDemo.
  ///
  /// In en, this message translates to:
  /// **'Try Demo mode'**
  String get accountsSwitchToDemo;

  /// No description provided for @accountsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get accountsActive;

  /// No description provided for @accountsLabel.
  ///
  /// In en, this message translates to:
  /// **'Account label'**
  String get accountsLabel;

  /// No description provided for @accountsServer.
  ///
  /// In en, this message translates to:
  /// **'SIP server'**
  String get accountsServer;

  /// No description provided for @accountsProxy.
  ///
  /// In en, this message translates to:
  /// **'SIP proxy (optional)'**
  String get accountsProxy;

  /// No description provided for @accountsDomain.
  ///
  /// In en, this message translates to:
  /// **'Domain'**
  String get accountsDomain;

  /// No description provided for @accountsUsername.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get accountsUsername;

  /// No description provided for @accountsAuthId.
  ///
  /// In en, this message translates to:
  /// **'Auth ID (optional)'**
  String get accountsAuthId;

  /// No description provided for @accountsPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get accountsPassword;

  /// No description provided for @accountsDisplayName.
  ///
  /// In en, this message translates to:
  /// **'Display name'**
  String get accountsDisplayName;

  /// No description provided for @accountsAdvancedSection.
  ///
  /// In en, this message translates to:
  /// **'Advanced SIP settings'**
  String get accountsAdvancedSection;

  /// No description provided for @accountsTransport.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get accountsTransport;

  /// No description provided for @accountsSrtp.
  ///
  /// In en, this message translates to:
  /// **'Media encryption (SRTP)'**
  String get accountsSrtp;

  /// No description provided for @accountsSrtpDisabled.
  ///
  /// In en, this message translates to:
  /// **'Disabled'**
  String get accountsSrtpDisabled;

  /// No description provided for @accountsSrtpOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get accountsSrtpOptional;

  /// No description provided for @accountsSrtpMandatory.
  ///
  /// In en, this message translates to:
  /// **'Mandatory'**
  String get accountsSrtpMandatory;

  /// No description provided for @accountsIce.
  ///
  /// In en, this message translates to:
  /// **'Enable ICE'**
  String get accountsIce;

  /// No description provided for @accountsPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish presence'**
  String get accountsPublish;

  /// No description provided for @accountsAllowRewrite.
  ///
  /// In en, this message translates to:
  /// **'Allow IP rewrite'**
  String get accountsAllowRewrite;

  /// No description provided for @accountsDisableSessionTimer.
  ///
  /// In en, this message translates to:
  /// **'Disable session timers'**
  String get accountsDisableSessionTimer;

  /// No description provided for @accountsDialingPrefix.
  ///
  /// In en, this message translates to:
  /// **'Dialing prefix'**
  String get accountsDialingPrefix;

  /// No description provided for @accountsDialPlan.
  ///
  /// In en, this message translates to:
  /// **'Dial plan'**
  String get accountsDialPlan;

  /// No description provided for @accountsVoicemail.
  ///
  /// In en, this message translates to:
  /// **'Voicemail number'**
  String get accountsVoicemail;

  /// No description provided for @accountsRegisterRefresh.
  ///
  /// In en, this message translates to:
  /// **'Register refresh (sec)'**
  String get accountsRegisterRefresh;

  /// No description provided for @accountsKeepAlive.
  ///
  /// In en, this message translates to:
  /// **'Keep-alive (sec)'**
  String get accountsKeepAlive;

  /// No description provided for @accountsDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get accountsDeleteConfirmTitle;

  /// No description provided for @accountsDeleteConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Remove account {label}?'**
  String accountsDeleteConfirmBody(String label);

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSectionAccounts.
  ///
  /// In en, this message translates to:
  /// **'Accounts'**
  String get settingsSectionAccounts;

  /// No description provided for @settingsSectionEngine.
  ///
  /// In en, this message translates to:
  /// **'Telephony engine'**
  String get settingsSectionEngine;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance & Material You'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio & Codecs'**
  String get settingsSectionAudio;

  /// No description provided for @settingsSectionRecording.
  ///
  /// In en, this message translates to:
  /// **'Call recording'**
  String get settingsSectionRecording;

  /// No description provided for @settingsSectionNetwork.
  ///
  /// In en, this message translates to:
  /// **'Network & SIP'**
  String get settingsSectionNetwork;

  /// No description provided for @settingsSectionBehavior.
  ///
  /// In en, this message translates to:
  /// **'Window & Tray'**
  String get settingsSectionBehavior;

  /// No description provided for @settingsEngineMode.
  ///
  /// In en, this message translates to:
  /// **'SIP backend'**
  String get settingsEngineMode;

  /// No description provided for @settingsEnginePjsip.
  ///
  /// In en, this message translates to:
  /// **'PJSIP (Native)'**
  String get settingsEnginePjsip;

  /// No description provided for @settingsEngineDemo.
  ///
  /// In en, this message translates to:
  /// **'Demo Simulator'**
  String get settingsEngineDemo;

  /// No description provided for @settingsEnginePjsipMissing.
  ///
  /// In en, this message translates to:
  /// **'Native PJSIP library is not available in this build — rebuild native core or switch to Demo mode.'**
  String get settingsEnginePjsipMissing;

  /// No description provided for @settingsThemeMode.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get settingsThemeMode;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get settingsThemeDark;

  /// No description provided for @settingsColorSource.
  ///
  /// In en, this message translates to:
  /// **'Color source'**
  String get settingsColorSource;

  /// No description provided for @settingsUseWindowsAccent.
  ///
  /// In en, this message translates to:
  /// **'Use Windows accent color'**
  String get settingsUseWindowsAccent;

  /// No description provided for @settingsColorVariant.
  ///
  /// In en, this message translates to:
  /// **'Material You style'**
  String get settingsColorVariant;

  /// No description provided for @settingsVariantExpressive.
  ///
  /// In en, this message translates to:
  /// **'Expressive'**
  String get settingsVariantExpressive;

  /// No description provided for @settingsVariantVibrant.
  ///
  /// In en, this message translates to:
  /// **'Vibrant'**
  String get settingsVariantVibrant;

  /// No description provided for @settingsVariantTonal.
  ///
  /// In en, this message translates to:
  /// **'Tonal'**
  String get settingsVariantTonal;

  /// No description provided for @settingsVariantFidelity.
  ///
  /// In en, this message translates to:
  /// **'Fidelity'**
  String get settingsVariantFidelity;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsLanguageRu.
  ///
  /// In en, this message translates to:
  /// **'Русский'**
  String get settingsLanguageRu;

  /// No description provided for @settingsLanguageEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get settingsLanguageEn;

  /// No description provided for @settingsLanguageLv.
  ///
  /// In en, this message translates to:
  /// **'Latviešu'**
  String get settingsLanguageLv;

  /// No description provided for @settingsCodecs.
  ///
  /// In en, this message translates to:
  /// **'Audio codecs'**
  String get settingsCodecs;

  /// No description provided for @settingsVad.
  ///
  /// In en, this message translates to:
  /// **'Voice Activity Detection (VAD)'**
  String get settingsVad;

  /// No description provided for @settingsEc.
  ///
  /// In en, this message translates to:
  /// **'Echo Cancellation (EC)'**
  String get settingsEc;

  /// No description provided for @settingsRecordingFormat.
  ///
  /// In en, this message translates to:
  /// **'Recording format'**
  String get settingsRecordingFormat;

  /// No description provided for @settingsRecordingFolder.
  ///
  /// In en, this message translates to:
  /// **'Recordings folder'**
  String get settingsRecordingFolder;

  /// No description provided for @settingsAutoRecording.
  ///
  /// In en, this message translates to:
  /// **'Record calls automatically'**
  String get settingsAutoRecording;

  /// No description provided for @settingsStunServer.
  ///
  /// In en, this message translates to:
  /// **'STUN server'**
  String get settingsStunServer;

  /// No description provided for @settingsEnableStun.
  ///
  /// In en, this message translates to:
  /// **'Enable STUN'**
  String get settingsEnableStun;

  /// No description provided for @settingsMinimizeToTray.
  ///
  /// In en, this message translates to:
  /// **'Minimize to tray on close'**
  String get settingsMinimizeToTray;

  /// No description provided for @settingsAlwaysOnTop.
  ///
  /// In en, this message translates to:
  /// **'Keep window always on top'**
  String get settingsAlwaysOnTop;

  /// No description provided for @settingsIncomingPopup.
  ///
  /// In en, this message translates to:
  /// **'Show separate popup window for incoming calls'**
  String get settingsIncomingPopup;

  /// No description provided for @settingsValidationRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required'**
  String get settingsValidationRequired;

  /// No description provided for @trayShow.
  ///
  /// In en, this message translates to:
  /// **'Open MaterialSIP'**
  String get trayShow;

  /// No description provided for @traySimulateIncoming.
  ///
  /// In en, this message translates to:
  /// **'Simulate incoming call'**
  String get traySimulateIncoming;

  /// No description provided for @trayExit.
  ///
  /// In en, this message translates to:
  /// **'Quit'**
  String get trayExit;

  /// No description provided for @demoPanelTitle.
  ///
  /// In en, this message translates to:
  /// **'Demo simulator'**
  String get demoPanelTitle;

  /// No description provided for @demoIncomingCall.
  ///
  /// In en, this message translates to:
  /// **'Trigger incoming'**
  String get demoIncomingCall;

  /// No description provided for @demoTriggerRegError.
  ///
  /// In en, this message translates to:
  /// **'Simulate reg error'**
  String get demoTriggerRegError;

  /// No description provided for @demoRestoreOnline.
  ///
  /// In en, this message translates to:
  /// **'Restore online'**
  String get demoRestoreOnline;

  /// No description provided for @snackbarSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get snackbarSaved;

  /// No description provided for @snackbarDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get snackbarDeleted;

  /// No description provided for @snackbarRecordingStarted.
  ///
  /// In en, this message translates to:
  /// **'Recording started'**
  String get snackbarRecordingStarted;

  /// No description provided for @snackbarRecordingSaved.
  ///
  /// In en, this message translates to:
  /// **'Recording saved to {path}'**
  String snackbarRecordingSaved(String path);

  /// No description provided for @snackbarTransferInitiated.
  ///
  /// In en, this message translates to:
  /// **'Transfer initiated'**
  String get snackbarTransferInitiated;

  /// No description provided for @snackbarConferenceMerged.
  ///
  /// In en, this message translates to:
  /// **'Calls merged into conference'**
  String get snackbarConferenceMerged;

  /// No description provided for @linesTitle.
  ///
  /// In en, this message translates to:
  /// **'Active lines'**
  String get linesTitle;

  /// No description provided for @lineUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown caller'**
  String get lineUnknown;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'lv', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'lv':
      return AppLocalizationsLv();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
