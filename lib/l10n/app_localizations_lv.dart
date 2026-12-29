// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Latvian (`lv`).
class AppLocalizationsLv extends AppLocalizations {
  AppLocalizationsLv([String locale = 'lv']) : super(locale);

  @override
  String get appTitle => 'MaterialSIP';

  @override
  String get navDialer => 'Tastatūra';

  @override
  String get navRecents => 'Vēsture';

  @override
  String get navContacts => 'Kontakti';

  @override
  String get navSettings => 'Iestatījumi';

  @override
  String get statusOffline => 'Bezsaistē';

  @override
  String get statusRegistering => 'Reģistrējas…';

  @override
  String get statusRegistered => 'Tiešsaistē';

  @override
  String get statusError => 'Kļūda';

  @override
  String get statusNoAccount => 'Nav konta';

  @override
  String get demoModeBadge => 'Demo';

  @override
  String get demoModeSubtitle => 'SIP dzinēja simulators';

  @override
  String get dialPlaceholder => 'Numurs vai SIP adrese';

  @override
  String get actionCall => 'Zvanīt';

  @override
  String get actionHangup => 'Beigt zvanu';

  @override
  String get actionAnswer => 'Atbildēt';

  @override
  String get actionDecline => 'Noraidīt';

  @override
  String get actionIgnore => 'Ignorēt';

  @override
  String get actionMute => 'Izslēgt mikr.';

  @override
  String get actionUnmute => 'Ieslēgt mikr.';

  @override
  String get actionHold => 'Aizturēt';

  @override
  String get actionResume => 'Turpināt';

  @override
  String get actionTransfer => 'Pāradresēt';

  @override
  String get actionAttendedTransfer => 'Ar konsultāciju';

  @override
  String get actionCompleteTransfer => 'Pabeigt pāradresāciju';

  @override
  String get actionBlindTransfer => 'Tiešā pāradresācija';

  @override
  String get actionConference => 'Konference';

  @override
  String get actionMergeCalls => 'Apvienot';

  @override
  String get actionSplitCall => 'Atdalīt';

  @override
  String get actionRecord => 'Ierakstīt';

  @override
  String get actionStopRecord => 'Beigt ierakstu';

  @override
  String get actionKeypad => 'Tastatūra';

  @override
  String get actionAddCall => 'Pievienot zvanu';

  @override
  String get actionRedial => 'Atkārtot';

  @override
  String get actionBackspace => 'Dzēst simbolu';

  @override
  String get actionClear => 'Notīrīt';

  @override
  String get actionSave => 'Saglabāt';

  @override
  String get actionCancel => 'Atcelt';

  @override
  String get actionDelete => 'Dzēst';

  @override
  String get actionEdit => 'Rediģēt';

  @override
  String get actionRetry => 'Mēģināt vēlreiz';

  @override
  String get actionClose => 'Aizvērt';

  @override
  String get actionAdd => 'Pievienot';

  @override
  String get actionSimulateIncoming => 'Simulēt ienākošo zvanu';

  @override
  String get callStateIncoming => 'Ienākošais zvans';

  @override
  String get callStateDialing => 'Zvana…';

  @override
  String get callStateRinging => 'Zvanīšana…';

  @override
  String get callStateConnecting => 'Savienojas…';

  @override
  String get callStateActive => 'Aktīvs zvans';

  @override
  String get callStateHeld => 'Aizturēts';

  @override
  String get callStateEnded => 'Zvans pabeigts';

  @override
  String get callStateFailed => 'Zvana kļūda';

  @override
  String callStateConference(int count) {
    return 'Konference ($count)';
  }

  @override
  String get callRecordingIndicator => 'REC';

  @override
  String callActiveBanner(String peer) {
    return 'Aktīvs zvans · $peer';
  }

  @override
  String get callTransferDialogTitle => 'Pāradresēt zvanu';

  @override
  String get callTransferTargetLabel => 'Saņēmēja numurs vai SIP adrese';

  @override
  String get callTransferTypeBlind => 'Tiešā';

  @override
  String get callTransferTypeAttended => 'Ar konsultāciju';

  @override
  String get callTransferActiveLine => 'Pāradresēt uz otru līniju';

  @override
  String get callAddParticipantTitle => 'Pievienot zvanu / Konference';

  @override
  String get callAudioQuickControls => 'Skaņas līmeņi';

  @override
  String get audioSpeaker => 'Skaļrunis';

  @override
  String get audioMicrophone => 'Mikrofons';

  @override
  String get audioRingDevice => 'Zvana ierīce';

  @override
  String get audioOutputDevice => 'Izvades ierīce';

  @override
  String get audioInputDevice => 'Ievades ierīce';

  @override
  String get audioMicBoost => 'Mikrofona pastiprinājums';

  @override
  String get recentsTitle => 'Zvanu vēsture';

  @override
  String get recentsSearchHint => 'Meklēt zvanos';

  @override
  String get recentsFilterAll => 'Visi';

  @override
  String get recentsFilterMissed => 'Neatbildētie';

  @override
  String get recentsFilterIncoming => 'Ienākošie';

  @override
  String get recentsFilterOutgoing => 'Izejošie';

  @override
  String get recentsEmptyTitle => 'Zvanu vēsture ir tukša';

  @override
  String get recentsEmptySubtitle =>
      'Šeit parādīsies jūsu ienākošie, izejošie un neatbildētie zvani.';

  @override
  String get recentsClearAll => 'Notīrīt vēsturi';

  @override
  String get recentsClearConfirmTitle => 'Notīrīt zvanu vēsturi?';

  @override
  String get recentsClearConfirmBody =>
      'Visi lokālie zvanu žurnāla ieraksti tiks neatgriezeniski dzēsti.';

  @override
  String get recentsDetailTitle => 'Zvana informācija';

  @override
  String get recentsDirectionIncoming => 'Ienākošais';

  @override
  String get recentsDirectionOutgoing => 'Izejošais';

  @override
  String get recentsDirectionMissed => 'Neatbildēts';

  @override
  String get recentsDuration => 'Ilgums';

  @override
  String get recentsTimestamp => 'Laiks';

  @override
  String get recentsSipInfo => 'SIP statuss';

  @override
  String get recentsAddToContacts => 'Saglabāt kontaktos';

  @override
  String get contactsTitle => 'Kontakti';

  @override
  String get contactsSearchHint => 'Meklēt kontaktus';

  @override
  String get contactsAdd => 'Jauns kontakts';

  @override
  String get contactsEdit => 'Rediģēt kontaktu';

  @override
  String get contactsEmptyTitle => 'Kontaktu vēl nav';

  @override
  String get contactsEmptySubtitle =>
      'Pievienojiet kontaktus vai iekšējos SIP numurus ātrai zvanīšanai.';

  @override
  String get contactsNameLabel => 'Vārds';

  @override
  String get contactsNumberLabel => 'Tālrunis vai SIP adrese';

  @override
  String get contactsNotesLabel => 'Piezīmes';

  @override
  String get contactsFavorite => 'Izlase';

  @override
  String get contactsDeleteConfirmTitle => 'Dzēst kontaktu?';

  @override
  String contactsDeleteConfirmBody(String name) {
    return 'Dzēst kontaktu «$name»?';
  }

  @override
  String get accountsTitle => 'SIP konti';

  @override
  String get accountsAdd => 'Pievienot kontu';

  @override
  String get accountsEdit => 'Rediģēt kontu';

  @override
  String get accountsEmptyTitle => 'Nav konfigurēts neviens SIP konts';

  @override
  String get accountsEmptySubtitle =>
      'Pievienojiet SIP kontu reāliem zvaniem vai ieslēdziet Demo režīmu, lai izmēģinātu saskarni.';

  @override
  String get accountsSwitchToDemo => 'Ieslēgt Demo režīmu';

  @override
  String get accountsActive => 'Aktīvs';

  @override
  String get accountsLabel => 'Konta nosaukums';

  @override
  String get accountsServer => 'SIP serveris';

  @override
  String get accountsProxy => 'SIP starpniekserveris (nav obligāts)';

  @override
  String get accountsDomain => 'Domēns';

  @override
  String get accountsUsername => 'Lietotājvārds';

  @override
  String get accountsAuthId => 'Autorizācijas ID (nav obligāts)';

  @override
  String get accountsPassword => 'Parole';

  @override
  String get accountsDisplayName => 'Attēlojamais vārds';

  @override
  String get accountsAdvancedSection => 'Papildu SIP iestatījumi';

  @override
  String get accountsTransport => 'Transports';

  @override
  String get accountsSrtp => 'Mediju šifrēšana (SRTP)';

  @override
  String get accountsSrtpDisabled => 'Izslēgta';

  @override
  String get accountsSrtpOptional => 'Neobligāta';

  @override
  String get accountsSrtpMandatory => 'Obligāta';

  @override
  String get accountsIce => 'Ieslēgt ICE';

  @override
  String get accountsPublish => 'Publicēt klātbūtni (Presence)';

  @override
  String get accountsAllowRewrite => 'Atļaut IP pārrakstīšanu';

  @override
  String get accountsDisableSessionTimer => 'Atspējot sesijas taimerus';

  @override
  String get accountsDialingPrefix => 'Numura prefikss';

  @override
  String get accountsDialPlan => 'Zvanīšanas plāns (Dial plan)';

  @override
  String get accountsVoicemail => 'Balss pasta numurs';

  @override
  String get accountsRegisterRefresh => 'Reģistrācijas atjaunošana (sek.)';

  @override
  String get accountsKeepAlive => 'Keep-Alive (sek.)';

  @override
  String get accountsDeleteConfirmTitle => 'Dzēst kontu?';

  @override
  String accountsDeleteConfirmBody(String label) {
    return 'Dzēst kontu «$label»?';
  }

  @override
  String get settingsTitle => 'Iestatījumi';

  @override
  String get settingsSectionAccounts => 'Konti';

  @override
  String get settingsSectionEngine => 'Telefonijas dzinējs';

  @override
  String get settingsSectionAppearance => 'Izskats un Material You';

  @override
  String get settingsSectionAudio => 'Skaņa un kodeki';

  @override
  String get settingsSectionRecording => 'Zvanu ierakstīšana';

  @override
  String get settingsSectionNetwork => 'Tīkls un SIP';

  @override
  String get settingsSectionBehavior => 'Logs un sistēmas tekne';

  @override
  String get settingsEngineMode => 'SIP dzinējs';

  @override
  String get settingsEnginePjsip => 'PJSIP (natīvais)';

  @override
  String get settingsEngineDemo => 'Demo simulators';

  @override
  String get settingsEnginePjsipMissing =>
      'Natīvā PJSIP bibliotēka šajā būvējumā nav pieejama — pārbūvējiet natīvo kodolu vai izvēlieties Demo režīmu.';

  @override
  String get settingsThemeMode => 'Tēma';

  @override
  String get settingsThemeSystem => 'Sistēmas';

  @override
  String get settingsThemeLight => 'Gaišā';

  @override
  String get settingsThemeDark => 'Tumšā';

  @override
  String get settingsColorSource => 'Krāsu avots';

  @override
  String get settingsUseWindowsAccent => 'Izmantot Windows akcenta krāsu';

  @override
  String get settingsColorVariant => 'Material You stils';

  @override
  String get settingsVariantExpressive => 'Izteiksmīgs';

  @override
  String get settingsVariantVibrant => 'Košs';

  @override
  String get settingsVariantTonal => 'Mierīgs';

  @override
  String get settingsVariantFidelity => 'Precīza krāsa';

  @override
  String get settingsLanguage => 'Valoda';

  @override
  String get settingsLanguageSystem => 'Sistēmas noklusējums';

  @override
  String get settingsLanguageRu => 'Русский';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageLv => 'Latviešu';

  @override
  String get settingsCodecs => 'Audio kodeki';

  @override
  String get settingsVad => 'Klusuma nomākšana (VAD)';

  @override
  String get settingsEc => 'Atbalss slāpēšana (EC)';

  @override
  String get settingsRecordingFormat => 'Ieraksta formāts';

  @override
  String get settingsRecordingFolder => 'Ierakstu mape';

  @override
  String get settingsAutoRecording => 'Ierakstīt zvanus automātiski';

  @override
  String get settingsStunServer => 'STUN serveris';

  @override
  String get settingsEnableStun => 'Ieslēgt STUN';

  @override
  String get settingsMinimizeToTray => 'Aizverot samazināt uz tekni';

  @override
  String get settingsAlwaysOnTop => 'Turēt logu virs citiem';

  @override
  String get settingsIncomingPopup => 'Atsevišķs logs ienākošajiem zvaniem';

  @override
  String get settingsValidationRequired => 'Obligāts lauks';

  @override
  String get trayShow => 'Atvērt MaterialSIP';

  @override
  String get traySimulateIncoming => 'Simulēt ienākošo zvanu';

  @override
  String get trayExit => 'Iziet';

  @override
  String get demoPanelTitle => 'Demo simulators';

  @override
  String get demoIncomingCall => 'Ienākošais zvans';

  @override
  String get demoTriggerRegError => 'Reģistrācijas kļūda';

  @override
  String get demoRestoreOnline => 'Atjaunot tiešsaisti';

  @override
  String get snackbarSaved => 'Saglabāts';

  @override
  String get snackbarDeleted => 'Dzēsts';

  @override
  String get snackbarRecordingStarted => 'Ieraksts sākts';

  @override
  String snackbarRecordingSaved(String path) {
    return 'Ieraksts saglabāts: $path';
  }

  @override
  String get snackbarTransferInitiated => 'Pāradresācija sākta';

  @override
  String get snackbarConferenceMerged => 'Zvani apvienoti konferencē';

  @override
  String get linesTitle => 'Aktīvās līnijas';

  @override
  String get lineUnknown => 'Nezināms zvanītājs';
}
