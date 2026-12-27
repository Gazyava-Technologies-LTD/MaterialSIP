import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';
import '../accounts/accounts_sheet.dart';
import '../active_call/active_call_view.dart';
import '../common/expressive_widgets.dart';
import '../contacts/contacts_view.dart';
import '../dialer/dialer_view.dart';
import '../incoming_call/incoming_call_view.dart';
import '../recents/recents_view.dart';
import '../settings/settings_view.dart';

/// Adaptive Material 3 navigation shell smoothly transitioning between:
/// - Compact (< 600dp): bottom NavigationBar + single pane
/// - Medium (600–839dp): NavigationRail + single pane
/// - Expanded (>= 840dp): NavigationRail + two-pane List-Detail / Supporting Pane
class AppShell extends StatefulWidget {
  const AppShell({
    super.key,
    required this.controller,
    this.externalIncomingPopupActive = false,
  });

  final AppController controller;
  final bool externalIncomingPopupActive;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _selectedIndex = 0;
  String? _dismissedIncomingCallId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final tokens = context.sipTokens;

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final snap = widget.controller.snapshot;
        final liveNonIncoming = snap.liveCalls
            .where((c) => c.state != CallState.incoming)
            .toList();
        final showFullCallStage =
            liveNonIncoming.isNotEmpty && !widget.controller.callStageMinimized;
        final incoming = snap.incomingCall;
        final showInAppIncoming = incoming != null &&
            !widget.externalIncomingPopupActive &&
            _dismissedIncomingCallId != incoming.callId;

        if (incoming == null && _dismissedIncomingCallId != null) {
          _dismissedIncomingCallId = null;
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final isCompact = width < 600;
            final isExpanded = width >= 840;

            final destinations = [
              (Icons.dialpad_rounded, Icons.dialpad_rounded, l10n.navDialer),
              (Icons.history_rounded, Icons.history_rounded, l10n.navRecents),
              (
                Icons.contacts_outlined,
                Icons.contacts_rounded,
                l10n.navContacts
              ),
              (
                Icons.settings_outlined,
                Icons.settings_rounded,
                l10n.navSettings
              ),
            ];

            final activeBody = showFullCallStage
                ? ActiveCallStage(
                    controller: widget.controller,
                    onMinimize: () =>
                        widget.controller.setCallStageMinimized(true),
                  )
                : switch (_selectedIndex) {
                    0 => DialerView(
                        controller: widget.controller,
                        isExpanded: isExpanded,
                      ),
                    1 => RecentsView(
                        controller: widget.controller,
                        isExpanded: isExpanded,
                      ),
                    2 => ContactsView(
                        controller: widget.controller,
                        isExpanded: isExpanded,
                      ),
                    _ => SettingsView(controller: widget.controller),
                  };

            final header = _TopStatusBar(
              controller: widget.controller,
              isCompact: isCompact,
              onOpenAccounts: () =>
                  showAccountsManagerSheet(context, widget.controller),
            );

            final mainColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                // Registration error recovery banner
                if (snap.registrationStatus == RegistrationStatus.error)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Material(
                      color: scheme.errorContainer,
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                      ),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: isCompact ? 8 : 10,
                        ),
                        child: constraints.maxWidth < 460
                            ? Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 1),
                                        child: Icon(
                                          Icons.error_outline_rounded,
                                          size: 20,
                                          color: scheme.onErrorContainer,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          snap.registrationMessage.isNotEmpty
                                              ? snap.registrationMessage
                                              : (snap.engineError ??
                                                  l10n.statusError),
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: context.textTheme.bodySmall
                                              ?.copyWith(
                                            color: scheme.onErrorContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(
                                      style: TextButton.styleFrom(
                                        foregroundColor:
                                            scheme.onErrorContainer,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        minimumSize: const Size(0, 32),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      onPressed:
                                          widget.controller.retryRegistration,
                                      child: Text(
                                        l10n.actionRetry,
                                        maxLines: 1,
                                        softWrap: false,
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Row(
                                children: [
                                  Icon(
                                    Icons.error_outline_rounded,
                                    color: scheme.onErrorContainer,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      snap.registrationMessage.isNotEmpty
                                          ? snap.registrationMessage
                                          : (snap.engineError ??
                                              l10n.statusError),
                                      maxLines: 3,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          context.textTheme.bodySmall?.copyWith(
                                        color: scheme.onErrorContainer,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    style: TextButton.styleFrom(
                                      foregroundColor: scheme.onErrorContainer,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                    ),
                                    onPressed:
                                        widget.controller.retryRegistration,
                                    child: Text(
                                      l10n.actionRetry,
                                      maxLines: 1,
                                      softWrap: false,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),

                // Minimized active call floating pill
                if (liveNonIncoming.isNotEmpty &&
                    widget.controller.callStageMinimized)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: _ActiveCallFloatingBanner(
                      call: liveNonIncoming.first,
                      onExpand: () =>
                          widget.controller.setCallStageMinimized(false),
                      onHangup: () => widget.controller
                          .hangupCall(liveNonIncoming.first.callId),
                    ),
                  ),

                // In-app incoming call overlay card (when native popup isn't active)
                if (showInAppIncoming)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: IncomingCallCard(
                      call: incoming,
                      accountLabel:
                          snap.activeAccount?.title ?? l10n.appTitle,
                      compact: isCompact,
                      onAnswer: () =>
                          widget.controller.answerCall(incoming.callId),
                      onDecline: () =>
                          widget.controller.declineCall(incoming.callId),
                      onIgnore: () => setState(
                        () => _dismissedIncomingCallId = incoming.callId,
                      ),
                    ),
                  ),

                Expanded(child: activeBody),
              ],
            );

            if (isCompact) {
              return Scaffold(
                body: SafeArea(child: mainColumn),
                bottomNavigationBar: NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (idx) {
                    setState(() => _selectedIndex = idx);
                    if (liveNonIncoming.isNotEmpty) {
                      widget.controller.setCallStageMinimized(true);
                    }
                  },
                  destinations: [
                    for (final d in destinations)
                      NavigationDestination(
                        icon: Icon(d.$1),
                        selectedIcon: Icon(d.$2),
                        label: d.$3,
                      ),
                  ],
                ),
              );
            }

            return Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    NavigationRail(
                      selectedIndex: _selectedIndex,
                      extended: width >= 1120,
                      labelType: width >= 1120
                          ? NavigationRailLabelType.none
                          : NavigationRailLabelType.all,
                      leading: Padding(
                        padding: const EdgeInsets.only(top: 12, bottom: 16),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: ShapeDecoration(
                            color: scheme.primaryContainer,
                            shape: RoundedSuperellipseBorder(
                              borderRadius:
                                  BorderRadius.circular(tokens.radiusMd),
                            ),
                          ),
                          child: Icon(
                            Icons.call_rounded,
                            color: scheme.onPrimaryContainer,
                          ),
                        ),
                      ),
                      onDestinationSelected: (idx) {
                        setState(() => _selectedIndex = idx);
                        if (liveNonIncoming.isNotEmpty) {
                          widget.controller.setCallStageMinimized(true);
                        }
                      },
                      destinations: [
                        for (final d in destinations)
                          NavigationRailDestination(
                            icon: Icon(d.$1),
                            selectedIcon: Icon(d.$2),
                            label: Text(d.$3),
                          ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: mainColumn),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _TopStatusBar extends StatelessWidget {
  const _TopStatusBar({
    required this.controller,
    required this.isCompact,
    required this.onOpenAccounts,
  });

  final AppController controller;
  final bool isCompact;
  final VoidCallback onOpenAccounts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final snap = controller.snapshot;

    return Padding(
      padding: EdgeInsets.fromLTRB(isCompact ? 16 : 20, 12, isCompact ? 12 : 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: AccountStatusCapsule(
                controller: controller,
                onTap: onOpenAccounts,
              ),
            ),
          ),
          if (snap.isDemoMode) ...[
            const SizedBox(width: 12),
            Tooltip(
              message: l10n.actionSimulateIncoming,
              child: IconButton.filledTonal(
                onPressed: () => controller.demoEngine?.simulateIncomingCall(),
                icon: const Icon(Icons.ring_volume_rounded),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ActiveCallFloatingBanner extends StatelessWidget {
  const _ActiveCallFloatingBanner({
    required this.call,
    required this.onExpand,
    required this.onHangup,
  });

  final CallSession call;
  final VoidCallback onExpand;
  final VoidCallback onHangup;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tokens = context.sipTokens;

    return Material(
      color: tokens.callAcceptContainer,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onExpand,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Icon(
                Icons.phone_in_talk_rounded,
                size: 20,
                color: tokens.onCallAcceptContainer,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n.callActiveBanner(call.displayTitle),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textTheme.labelLarge?.copyWith(
                    color: tokens.onCallAcceptContainer,
                  ),
                ),
              ),
              IconButton(
                tooltip: l10n.actionHangup,
                style: IconButton.styleFrom(
                  backgroundColor: context.colorScheme.error,
                  foregroundColor: context.colorScheme.onError,
                  minimumSize: const Size(38, 38),
                ),
                onPressed: onHangup,
                icon: const Icon(Icons.call_end_rounded, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
