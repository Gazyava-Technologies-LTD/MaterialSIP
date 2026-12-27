// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get appTitle => 'MaterialSIP';

  @override
  String get navDialer => 'Набор';

  @override
  String get navRecents => 'История';

  @override
  String get navContacts => 'Контакты';

  @override
  String get navSettings => 'Настройки';

  @override
  String get statusOffline => 'Не в сети';

  @override
  String get statusRegistering => 'Регистрация…';

  @override
  String get statusRegistered => 'В сети';

  @override
  String get statusError => 'Ошибка';

  @override
  String get statusNoAccount => 'Нет аккаунта';

  @override
  String get demoModeBadge => 'Демо';

  @override
  String get demoModeSubtitle => 'Симулятор SIP-движка';

  @override
  String get dialPlaceholder => 'Номер или SIP-адрес';

  @override
  String get actionCall => 'Позвонить';

  @override
  String get actionHangup => 'Завершить';

  @override
  String get actionAnswer => 'Ответить';

  @override
  String get actionDecline => 'Отклонить';

  @override
  String get actionIgnore => 'Игнорировать';

  @override
  String get actionMute => 'Микрофон';

  @override
  String get actionUnmute => 'Вкл. микрофон';

  @override
  String get actionHold => 'Удержать';

  @override
  String get actionResume => 'Продолжить';

  @override
  String get actionTransfer => 'Перевести';

  @override
  String get actionAttendedTransfer => 'С консультацией';

  @override
  String get actionCompleteTransfer => 'Завершить перевод';

  @override
  String get actionBlindTransfer => 'Слепой перевод';

  @override
  String get actionConference => 'Конференция';

  @override
  String get actionMergeCalls => 'Объединить';

  @override
  String get actionSplitCall => 'Разделить';

  @override
  String get actionRecord => 'Запись';

  @override
  String get actionStopRecord => 'Стоп запись';

  @override
  String get actionKeypad => 'Клавиши';

  @override
  String get actionAddCall => 'Ещё вызов';

  @override
  String get actionRedial => 'Повтор';

  @override
  String get actionBackspace => 'Стереть символ';

  @override
  String get actionClear => 'Очистить';

  @override
  String get actionSave => 'Сохранить';

  @override
  String get actionCancel => 'Отмена';

  @override
  String get actionDelete => 'Удалить';

  @override
  String get actionEdit => 'Изменить';

  @override
  String get actionRetry => 'Повторить';

  @override
  String get actionClose => 'Закрыть';

  @override
  String get actionAdd => 'Добавить';

  @override
  String get actionSimulateIncoming => 'Тест входящего звонка';

  @override
  String get callStateIncoming => 'Входящий вызов';

  @override
  String get callStateDialing => 'Набор номера…';

  @override
  String get callStateRinging => 'Идут гудки…';

  @override
  String get callStateConnecting => 'Соединение…';

  @override
  String get callStateActive => 'Разговор';

  @override
  String get callStateHeld => 'На удержании';

  @override
  String get callStateEnded => 'Вызов завершён';

  @override
  String get callStateFailed => 'Сбой вызова';

  @override
  String callStateConference(int count) {
    return 'Конференция ($count)';
  }

  @override
  String get callRecordingIndicator => 'ЗАП';

  @override
  String callActiveBanner(String peer) {
    return 'Активный вызов · $peer';
  }

  @override
  String get callTransferDialogTitle => 'Перевод вызова';

  @override
  String get callTransferTargetLabel => 'Номер или SIP-адрес получателя';

  @override
  String get callTransferTypeBlind => 'Слепой';

  @override
  String get callTransferTypeAttended => 'С консультацией';

  @override
  String get callTransferActiveLine => 'Перевести на вторую линию';

  @override
  String get callAddParticipantTitle => 'Новый вызов / Конференция';

  @override
  String get callAudioQuickControls => 'Громкость и звук';

  @override
  String get audioSpeaker => 'Динамик';

  @override
  String get audioMicrophone => 'Микрофон';

  @override
  String get audioRingDevice => 'Устройство звонка';

  @override
  String get audioOutputDevice => 'Динамик';

  @override
  String get audioInputDevice => 'Микрофон';

  @override
  String get audioMicBoost => 'Усиление микрофона';

  @override
  String get recentsTitle => 'История вызовов';

  @override
  String get recentsSearchHint => 'Поиск по истории';

  @override
  String get recentsFilterAll => 'Все';

  @override
  String get recentsFilterMissed => 'Пропущенные';

  @override
  String get recentsFilterIncoming => 'Входящие';

  @override
  String get recentsFilterOutgoing => 'Исходящие';

  @override
  String get recentsEmptyTitle => 'История пуста';

  @override
  String get recentsEmptySubtitle =>
      'Здесь появятся ваши входящие, исходящие и пропущенные вызовы.';

  @override
  String get recentsClearAll => 'Очистить историю';

  @override
  String get recentsClearConfirmTitle => 'Очистить историю вызовов?';

  @override
  String get recentsClearConfirmBody =>
      'Все локальные записи о звонках будут удалены без возможности восстановления.';

  @override
  String get recentsDetailTitle => 'Детали вызова';

  @override
  String get recentsDirectionIncoming => 'Входящий';

  @override
  String get recentsDirectionOutgoing => 'Исходящий';

  @override
  String get recentsDirectionMissed => 'Пропущенный';

  @override
  String get recentsDuration => 'Длительность';

  @override
  String get recentsTimestamp => 'Время';

  @override
  String get recentsSipInfo => 'Статус SIP';

  @override
  String get recentsAddToContacts => 'В контакты';

  @override
  String get contactsTitle => 'Контакты';

  @override
  String get contactsSearchHint => 'Поиск контактов';

  @override
  String get contactsAdd => 'Новый контакт';

  @override
  String get contactsEdit => 'Редактировать контакт';

  @override
  String get contactsEmptyTitle => 'Контактов пока нет';

  @override
  String get contactsEmptySubtitle =>
      'Добавьте номера или внутренние SIP-линии для быстрого вызова.';

  @override
  String get contactsNameLabel => 'Имя';

  @override
  String get contactsNumberLabel => 'Номер или SIP-адрес';

  @override
  String get contactsNotesLabel => 'Заметка';

  @override
  String get contactsFavorite => 'Избранный';

  @override
  String get contactsDeleteConfirmTitle => 'Удалить контакт?';

  @override
  String contactsDeleteConfirmBody(String name) {
    return 'Удалить контакт «$name»?';
  }

  @override
  String get accountsTitle => 'SIP-аккаунты';

  @override
  String get accountsAdd => 'Добавить аккаунт';

  @override
  String get accountsEdit => 'Настройка аккаунта';

  @override
  String get accountsEmptyTitle => 'Нет настроенных аккаунтов';

  @override
  String get accountsEmptySubtitle =>
      'Добавьте SIP-аккаунт для реальных звонков или включите Демо-режим для проверки интерфейса.';

  @override
  String get accountsSwitchToDemo => 'Включить Демо-режим';

  @override
  String get accountsActive => 'Активен';

  @override
  String get accountsLabel => 'Название аккаунта';

  @override
  String get accountsServer => 'SIP-сервер';

  @override
  String get accountsProxy => 'SIP-прокси (необязательно)';

  @override
  String get accountsDomain => 'Домен';

  @override
  String get accountsUsername => 'Имя пользователя';

  @override
  String get accountsAuthId => 'Логин авторизации (Auth ID)';

  @override
  String get accountsPassword => 'Пароль';

  @override
  String get accountsDisplayName => 'Отображаемое имя';

  @override
  String get accountsAdvancedSection => 'Дополнительные параметры SIP';

  @override
  String get accountsTransport => 'Транспорт';

  @override
  String get accountsSrtp => 'Шифрование медиа (SRTP)';

  @override
  String get accountsSrtpDisabled => 'Выключено';

  @override
  String get accountsSrtpOptional => 'Опционально';

  @override
  String get accountsSrtpMandatory => 'Обязательно';

  @override
  String get accountsIce => 'Включить ICE';

  @override
  String get accountsPublish => 'Публиковать статус (Presence)';

  @override
  String get accountsAllowRewrite => 'Перезапись IP-адреса';

  @override
  String get accountsDisableSessionTimer => 'Отключить таймеры сессии';

  @override
  String get accountsDialingPrefix => 'Префикс набора';

  @override
  String get accountsDialPlan => 'План набора (Dial plan)';

  @override
  String get accountsVoicemail => 'Номер голосовой почты';

  @override
  String get accountsRegisterRefresh => 'Обновление регистрации (сек)';

  @override
  String get accountsKeepAlive => 'Keep-Alive (сек)';

  @override
  String get accountsDeleteConfirmTitle => 'Удалить аккаунт?';

  @override
  String accountsDeleteConfirmBody(String label) {
    return 'Удалить аккаунт «$label»?';
  }

  @override
  String get settingsTitle => 'Настройки';

  @override
  String get settingsSectionAccounts => 'Аккаунты';

  @override
  String get settingsSectionEngine => 'Движок телефонии';

  @override
  String get settingsSectionAppearance => 'Оформление и Material You';

  @override
  String get settingsSectionAudio => 'Звук и кодеки';

  @override
  String get settingsSectionRecording => 'Запись разговоров';

  @override
  String get settingsSectionNetwork => 'Сеть и SIP';

  @override
  String get settingsSectionBehavior => 'Окно и трей';

  @override
  String get settingsEngineMode => 'SIP-движок';

  @override
  String get settingsEnginePjsip => 'PJSIP (нативный)';

  @override
  String get settingsEngineDemo => 'Демо-симулятор';

  @override
  String get settingsEnginePjsipMissing =>
      'Библиотека materialsip_core.dll не найдена — запустите scripts/build_native.ps1 или выберите Демо-режим.';

  @override
  String get settingsThemeMode => 'Тема';

  @override
  String get settingsThemeSystem => 'Системная';

  @override
  String get settingsThemeLight => 'Светлая';

  @override
  String get settingsThemeDark => 'Тёмная';

  @override
  String get settingsColorSource => 'Источник палитры';

  @override
  String get settingsUseWindowsAccent => 'Брать акцентный цвет из Windows';

  @override
  String get settingsColorVariant => 'Стиль Material You';

  @override
  String get settingsVariantExpressive => 'Выразительный';

  @override
  String get settingsVariantVibrant => 'Насыщенный';

  @override
  String get settingsVariantTonal => 'Спокойный';

  @override
  String get settingsVariantFidelity => 'Точный цвет';

  @override
  String get settingsLanguage => 'Язык интерфейса';

  @override
  String get settingsLanguageSystem => 'Как в системе';

  @override
  String get settingsLanguageRu => 'Русский';

  @override
  String get settingsLanguageEn => 'English';

  @override
  String get settingsLanguageLv => 'Latviešu';

  @override
  String get settingsCodecs => 'Аудиокодеки';

  @override
  String get settingsVad => 'Подавление пауз (VAD)';

  @override
  String get settingsEc => 'Эхоподавление (EC)';

  @override
  String get settingsRecordingFormat => 'Формат записи';

  @override
  String get settingsRecordingFolder => 'Папка записей';

  @override
  String get settingsAutoRecording => 'Записывать все вызовы автоматически';

  @override
  String get settingsStunServer => 'STUN-сервер';

  @override
  String get settingsEnableStun => 'Включить STUN';

  @override
  String get settingsMinimizeToTray => 'Сворачивать в трей при закрытии';

  @override
  String get settingsAlwaysOnTop => 'Окно поверх остальных';

  @override
  String get settingsIncomingPopup => 'Отдельное окно для входящего звонка';

  @override
  String get settingsValidationRequired => 'Обязательное поле';

  @override
  String get trayShow => 'Открыть MaterialSIP';

  @override
  String get traySimulateIncoming => 'Тест входящего звонка';

  @override
  String get trayExit => 'Выход';

  @override
  String get demoPanelTitle => 'Демо-симулятор';

  @override
  String get demoIncomingCall => 'Входящий звонок';

  @override
  String get demoTriggerRegError => 'Ошибка регистрации';

  @override
  String get demoRestoreOnline => 'Вернуть «В сети»';

  @override
  String get snackbarSaved => 'Сохранено';

  @override
  String get snackbarDeleted => 'Удалено';

  @override
  String get snackbarRecordingStarted => 'Запись начата';

  @override
  String snackbarRecordingSaved(String path) {
    return 'Запись сохранена: $path';
  }

  @override
  String get snackbarTransferInitiated => 'Перевод инициирован';

  @override
  String get snackbarConferenceMerged => 'Вызовы объединены в конференцию';

  @override
  String get linesTitle => 'Активные линии';

  @override
  String get lineUnknown => 'Неизвестный абонент';
}
