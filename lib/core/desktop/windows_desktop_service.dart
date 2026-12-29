import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../l10n/app_localizations.dart';
import '../app_controller.dart';
import '../models/sip_models.dart';
import '../sip/sip_engine.dart';

/// Bridges Flutter state to the lightweight native system tray,
/// window behavior (minimize-to-tray, always-on-top, min size), and
/// standalone always-on-top Incoming Call popup window (Windows Win32 and
/// Linux/KDE StatusNotifierItem + dbusmenu).
class WindowsDesktopService {
  WindowsDesktopService({required this.controller});

  static const MethodChannel _channel = MethodChannel('com.materialsip/desktop');

  final AppController controller;
  final Set<String> _ignoredIncomingIds = {};

  bool _attached = false;
  bool _popupVisible = false;
  String? _activePopupCallId;
  AppLocalizations? _lastL10n;
  ThemeData? _lastTheme;

  bool get _isSupportedDesktop => Platform.isWindows || Platform.isLinux;
  bool get _supportsNativeTones => Platform.isWindows || Platform.isAndroid;

  bool get isNativePopupActive => Platform.isWindows && _popupVisible;

  Future<void> attach() async {
    if ((!_isSupportedDesktop && !_supportsNativeTones) || _attached) {
      return;
    }
    _attached = true;
    _channel.setMethodCallHandler(_handleNativeCall);
    await syncWindowBehavior();
  }

  Future<void> syncLocalizationAndTheme(
    AppLocalizations l10n,
    ThemeData theme,
  ) async {
    _lastL10n = l10n;
    _lastTheme = theme;
    if (!_isSupportedDesktop || !_attached) {
      return;
    }
    await syncWindowBehavior();
    await syncSnapshot(controller.snapshot);
  }

  Future<void> syncWindowBehavior() async {
    if (!_isSupportedDesktop || !_attached) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('configureWindow', {
        'minimizeToTray': controller.settings.minimizeToTray,
        'alwaysOnTop': controller.settings.alwaysOnTop,
        'minWidth': 340,
        'minHeight': 560,
        'isDark': _lastTheme?.brightness == Brightness.dark,
        'followSystemTheme':
            controller.settings.themeMode == ThemeMode.system,
      });
    } on MissingPluginException {
      // Safe no-op in widget tests or unsupported hosts.
    }
  }

  Future<void> syncSnapshot(SipSnapshot snapshot) async {
    if (!_isSupportedDesktop || !_attached) {
      return;
    }

    final l10n = _lastL10n;
    final hasLiveCall = snapshot.liveCalls.isNotEmpty;
    final trayStatus = hasLiveCall
        ? 'calling'
        : switch (snapshot.registrationStatus) {
            RegistrationStatus.registered => 'online',
            RegistrationStatus.error => 'error',
            _ => 'offline',
          };

    final accountName = snapshot.activeAccount?.title ??
        controller.activeAccount?.title ??
        'MaterialSIP';
    final statusText = hasLiveCall
        ? (l10n?.callStateActive ?? 'Active call')
        : switch (snapshot.registrationStatus) {
            RegistrationStatus.registered => l10n?.statusRegistered ?? 'Online',
            RegistrationStatus.registering =>
              l10n?.statusRegistering ?? 'Registering…',
            RegistrationStatus.error => l10n?.statusError ?? 'Error',
            RegistrationStatus.noAccount =>
              l10n?.statusNoAccount ?? 'No account',
            RegistrationStatus.offline => l10n?.statusOffline ?? 'Offline',
          };

    try {
      await _channel.invokeMethod<void>('updateTray', {
        'status': trayStatus,
        'tooltip': 'MaterialSIP — $statusText ($accountName)',
        'showLabel': l10n?.trayShow ?? 'Open MaterialSIP',
        'simulateLabel': l10n?.traySimulateIncoming ?? 'Simulate incoming call',
        'exitLabel': l10n?.trayExit ?? 'Quit',
        'showSimulate': snapshot.isDemoMode,
        'isDark': _lastTheme?.brightness == Brightness.dark,
        'followSystemTheme':
            controller.settings.themeMode == ThemeMode.system,
      });
    } on MissingPluginException {
      return;
    }

    if (!Platform.isWindows) {
      return;
    }

    final incoming = snapshot.incomingCall;
    if (incoming == null) {
      _ignoredIncomingIds.clear();
      if (_popupVisible) {
        _popupVisible = false;
        _activePopupCallId = null;
        await _hidePopup();
      }
      return;
    }

    if (!controller.settings.incomingPopupEnabled ||
        _ignoredIncomingIds.contains(incoming.callId)) {
      if (_popupVisible) {
        _popupVisible = false;
        _activePopupCallId = null;
        await _hidePopup();
      }
      return;
    }

    if (_activePopupCallId != incoming.callId || !_popupVisible) {
      _activePopupCallId = incoming.callId;
      _popupVisible = true;
      await _showIncomingPopup(incoming, accountName);
    }
  }

  Future<void> _showIncomingPopup(CallSession call, String accountName) async {
    final l10n = _lastL10n;
    final theme = _lastTheme;
    final scheme = theme?.colorScheme;
    final tokens = theme?.extension<MaterialSipTokens>();

    try {
      await _channel.invokeMethod<void>('showIncomingPopup', {
        'callId': call.callId,
        'subtitle':
            '${l10n?.callStateIncoming ?? 'Incoming call'} · $accountName',
        'callerName': call.displayTitle,
        'callerNumber':
            call.remoteName.isNotEmpty && call.remoteName != call.remoteNumber
                ? call.remoteNumber
                : '',
        'answerLabel': l10n?.actionAnswer ?? 'Answer',
        'declineLabel': l10n?.actionDecline ?? 'Decline',
        'ignoreLabel': l10n?.actionIgnore ?? 'Ignore',
        'surfaceColor':
            (scheme?.surfaceContainerHigh ?? const Color(0xFF23252A)).toARGB32(),
        'borderColor':
            (scheme?.primary ?? const Color(0xFF1A73E8)).toARGB32(),
        'onSurfaceColor':
            (scheme?.onSurface ?? const Color(0xFFE6E1E5)).toARGB32(),
        'onSurfaceVariantColor':
            (scheme?.onSurfaceVariant ?? const Color(0xFFCAC4D0)).toARGB32(),
        'avatarBgColor':
            (scheme?.primaryContainer ?? const Color(0xFFD3E3FD)).toARGB32(),
        'avatarFgColor':
            (scheme?.onPrimaryContainer ?? const Color(0xFF041E49)).toARGB32(),
        'acceptBgColor':
            (tokens?.callAccept ?? const Color(0xFF146C2E)).toARGB32(),
        'acceptFgColor':
            (tokens?.onCallAccept ?? const Color(0xFFFFFFFF)).toARGB32(),
        'declineBgColor':
            (scheme?.errorContainer ?? const Color(0xFFF9DEDC)).toARGB32(),
        'declineFgColor':
            (scheme?.onErrorContainer ?? const Color(0xFF410E0B)).toARGB32(),
      });
    } on MissingPluginException {
      _popupVisible = false;
    }
  }

  Future<void> _hidePopup() async {
    try {
      await _channel.invokeMethod<void>('hideIncomingPopup');
    } on MissingPluginException {
      // Ignore outside Windows host.
    }
  }

  Future<void> playDtmfTone(String digit, {double? volume}) async {
    if (!_supportsNativeTones || !_attached || digit.isEmpty) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('playDtmfTone', {
        'digit': digit[0],
        'volume': volume ?? controller.settings.speakerVolume,
      });
    } on MissingPluginException {
      // Ignore outside supported native hosts.
    }
  }

  Future<void> playHangupTone({double? volume}) async {
    if (!_supportsNativeTones || !_attached) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('playHangupTone', {
        'volume': volume ?? controller.settings.speakerVolume,
      });
    } on MissingPluginException {
      // Ignore outside supported native hosts.
    }
  }

  Future<bool> ensureAudioPermission() async {
    if (!Platform.isAndroid) {
      return true;
    }
    try {
      final granted =
          await _channel.invokeMethod<bool>('ensureAudioPermission');
      return granted ?? false;
    } on MissingPluginException {
      return true;
    }
  }

  Future<void> setCallAudioMode({
    required bool inCall,
    required bool speakerphone,
  }) async {
    if (!Platform.isAndroid) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('setCallAudioMode', {
        'inCall': inCall,
        'speakerphone': speakerphone,
      });
    } on MissingPluginException {
      // Ignore outside Android host.
    }
  }

  Future<void> showMainWindow() async {
    if (!_isSupportedDesktop || !_attached) {
      return;
    }
    try {
      await _channel.invokeMethod<void>('showMainWindow');
    } on MissingPluginException {
      // Ignore.
    }
  }

  Future<dynamic> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'traySimulateIncoming':
        controller.demoEngine?.simulateIncomingCall();
      case 'incomingAction':
        final args = (call.arguments as Map<Object?, Object?>?) ?? const {};
        final callId = args['callId']?.toString() ?? '';
        final action = args['action']?.toString() ?? '';
        _popupVisible = false;
        _activePopupCallId = null;
        if (callId.isEmpty) {
          return;
        }
        if (action == 'answer') {
          await showMainWindow();
          await controller.answerCall(callId);
        } else if (action == 'decline') {
          await controller.declineCall(callId);
        } else if (action == 'ignore') {
          _ignoredIncomingIds.add(callId);
        }
    }
  }

  void dispose() {
    if (_attached) {
      _channel.setMethodCallHandler(null);
      _attached = false;
    }
  }
}
