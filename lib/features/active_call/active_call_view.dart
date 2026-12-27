import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';
import '../common/expressive_widgets.dart';

/// Expressive Material 3 Active Call Stage supporting multi-line hold/swap,
/// DTMF keypad, blind & attended transfer, conference merge/split, and recording.
class ActiveCallStage extends StatefulWidget {
  const ActiveCallStage({
    super.key,
    required this.controller,
    required this.onMinimize,
  });

  final AppController controller;
  final VoidCallback onMinimize;

  @override
  State<ActiveCallStage> createState() => _ActiveCallStageState();
}

class _ActiveCallStageState extends State<ActiveCallStage> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  String? _selectedCallId;
  bool _showKeypad = false;
  String _dtmfHistory = '';

  static const _dtmfKeys = [
    '1', '2', '3',
    '4', '5', '6',
    '7', '8', '9',
    '*', '0', '#',
  ];

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    super.dispose();
  }

  CallSession? _resolveFocusedCall(List<CallSession> liveCalls) {
    if (liveCalls.isEmpty) {
      return null;
    }
    if (_selectedCallId != null) {
      for (final c in liveCalls) {
        if (c.callId == _selectedCallId) {
          return c;
        }
      }
    }
    return widget.controller.snapshot.primaryCall ?? liveCalls.first;
  }

  String _stateLabel(AppLocalizations l10n, CallSession call, int confCount) {
    if (call.isInConference && confCount >= 2) {
      return l10n.callStateConference(confCount);
    }
    return switch (call.state) {
      CallState.incoming => l10n.callStateIncoming,
      CallState.dialing => l10n.callStateDialing,
      CallState.ringing => l10n.callStateRinging,
      CallState.connecting => l10n.callStateConnecting,
      CallState.active => l10n.callStateActive,
      CallState.held => l10n.callStateHeld,
      CallState.ended => l10n.callStateEnded,
      CallState.failed => l10n.callStateFailed,
    };
  }

  Future<void> _openTransferDialog(
    BuildContext context,
    CallSession call,
    List<CallSession> otherCalls,
  ) async {
    final l10n = AppLocalizations.of(context);
    final targetCtrl = TextEditingController();
    var isAttended = false;
    final messenger = ScaffoldMessenger.of(context);

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            title: Text(l10n.callTransferDialogTitle),
            content: SizedBox(
              width: 400,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (otherCalls.isNotEmpty) ...[
                    Text(
                      l10n.callTransferActiveLine,
                      style: ctx.textTheme.labelLarge?.copyWith(
                        color: ctx.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    for (final peer in otherCalls)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FilledButton.tonalIcon(
                          onPressed: () async {
                            Navigator.of(ctx).pop();
                            await widget.controller.attendedTransfer(
                              call.callId,
                              peer.callId,
                            );
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(l10n.snackbarTransferInitiated),
                              ),
                            );
                          },
                          icon: const Icon(Icons.swap_calls_rounded),
                          label: Text(
                            '${l10n.actionCompleteTransfer}: ${peer.displayTitle}',
                          ),
                        ),
                      ),
                    const Divider(height: 20),
                  ],
                  SegmentedButton<bool>(
                    segments: [
                      ButtonSegment(
                        value: false,
                        label: Text(l10n.callTransferTypeBlind),
                        icon: const Icon(Icons.phone_forwarded_rounded),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text(l10n.callTransferTypeAttended),
                        icon: const Icon(Icons.swap_horiz_rounded),
                      ),
                    ],
                    selected: {isAttended},
                    onSelectionChanged: (sel) =>
                        setDialogState(() => isAttended = sel.first),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: targetCtrl,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: l10n.callTransferTargetLabel,
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(l10n.actionCancel),
              ),
              FilledButton(
                onPressed: () async {
                  final dest = targetCtrl.text.trim();
                  if (dest.isEmpty) {
                    return;
                  }
                  Navigator.of(ctx).pop();
                  if (isAttended) {
                    // Dial second line for consultation; user then completes transfer.
                    await widget.controller.dial(dest);
                  } else {
                    await widget.controller.blindTransfer(call.callId, dest);
                    messenger.showSnackBar(
                      SnackBar(content: Text(l10n.snackbarTransferInitiated)),
                    );
                  }
                },
                child: Text(
                  isAttended ? l10n.actionCall : l10n.actionTransfer,
                ),
              ),
            ],
          );
        },
      ),
    );
    targetCtrl.dispose();
  }

  Future<void> _openAddCallDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final destCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.callAddParticipantTitle),
        content: SizedBox(
          width: 380,
          child: TextField(
            controller: destCtrl,
            autofocus: true,
            decoration: InputDecoration(labelText: l10n.dialPlaceholder),
            onSubmitted: (v) async {
              if (v.trim().isNotEmpty) {
                Navigator.of(ctx).pop();
                await widget.controller.dial(v.trim());
              }
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(l10n.actionCancel),
          ),
          FilledButton.icon(
            onPressed: () async {
              final target = destCtrl.text.trim();
              if (target.isEmpty) return;
              Navigator.of(ctx).pop();
              await widget.controller.dial(target);
            },
            icon: const Icon(Icons.add_call),
            label: Text(l10n.actionCall),
          ),
        ],
      ),
    );
    destCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final tokens = context.sipTokens;
    final snap = widget.controller.snapshot;
    final liveCalls = snap.liveCalls
        .where((c) => c.state != CallState.incoming)
        .toList();
    final focused = _resolveFocusedCall(liveCalls);

    if (focused == null) {
      return const SizedBox.shrink();
    }

    final otherCalls = liveCalls
        .where((c) => c.callId != focused.callId && c.isConnected)
        .toList();
    final connectedCount = liveCalls.where((c) => c.isConnected).length;
    final confCalls = snap.conferenceCalls;
    final inConference = snap.hasConference && focused.isInConference;
    final duration = focused.durationAt(_now);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top bar: minimize back to tabs + active lines count + Add call
              Row(
                children: [
                  FilledButton.tonalIcon(
                    onPressed: widget.onMinimize,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    label: Text(l10n.navDialer),
                  ),
                  const Spacer(),
                  if (focused.isRecording)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: ShapeDecoration(
                        color: tokens.recordingContainer,
                        shape: const StadiumBorder(),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.fiber_manual_record_rounded,
                            size: 12,
                            color: tokens.recording,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            l10n.callRecordingIndicator,
                            style: context.textTheme.labelMedium?.copyWith(
                              color: tokens.onRecordingContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: l10n.actionAddCall,
                    onPressed: () => _openAddCallDialog(context),
                    icon: const Icon(Icons.add_call),
                  ),
                ],
              ),

              // Multi-line switcher strip
              if (liveCalls.length > 1) ...[
                const SizedBox(height: 12),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: liveCalls.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final line = liveCalls[index];
                      final selected = line.callId == focused.callId;
                      return ChoiceChip(
                        selected: selected,
                        avatar: Icon(
                          line.isInConference
                              ? Icons.groups_rounded
                              : (line.isHeld
                                  ? Icons.pause_circle_outline_rounded
                                  : Icons.phone_in_talk_rounded),
                          size: 18,
                        ),
                        label: Text(
                          '${line.displayTitle} · ${line.isHeld ? l10n.callStateHeld : formatCallDuration(line.durationAt(_now))}',
                        ),
                        onSelected: (_) {
                          setState(() => _selectedCallId = line.callId);
                          if (line.isHeld && !line.isInConference) {
                            widget.controller.toggleHold(line.callId);
                          }
                        },
                      );
                    },
                  ),
                ),
              ],

              const SizedBox(height: 16),

              // Expressive caller hero surface
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: ShapeDecoration(
                          color: focused.isHeld
                              ? scheme.surfaceContainerHigh
                              : scheme.surfaceContainer,
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(tokens.radiusXl),
                            side: BorderSide(
                              color: inConference
                                  ? scheme.tertiary.withValues(alpha: 0.45)
                                  : scheme.outlineVariant,
                            ),
                          ),
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: ShapeDecoration(
                                color: inConference
                                    ? scheme.tertiaryContainer
                                    : scheme.primaryContainer,
                                shape: RoundedSuperellipseBorder(
                                  borderRadius:
                                      BorderRadius.circular(tokens.radiusLg),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: inConference
                                  ? Icon(
                                      Icons.groups_rounded,
                                      size: 36,
                                      color: scheme.onTertiaryContainer,
                                    )
                                  : Text(
                                      avatarInitials(focused.displayTitle),
                                      style: context.textTheme.headlineMedium
                                          ?.copyWith(
                                        color: scheme.onPrimaryContainer,
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              inConference
                                  ? l10n.callStateConference(confCalls.length)
                                  : focused.displayTitle,
                              textAlign: TextAlign.center,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.headlineMedium?.copyWith(
                                color: scheme.onSurface,
                              ),
                            ),
                            if (!inConference &&
                                focused.remoteName.isNotEmpty &&
                                focused.remoteName != focused.remoteNumber) ...[
                              const SizedBox(height: 4),
                              Text(
                                focused.remoteNumber,
                                style: context.textTheme.bodyMedium?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontFeatures: MaterialSipTheme.tabularFigures,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: focused.isHeld
                                        ? tokens.statusWarningContainer
                                        : tokens.statusOnlineContainer,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    focused.isConnected
                                        ? '${_stateLabel(l10n, focused, confCalls.length)} · ${formatCallDuration(duration)}'
                                        : _stateLabel(
                                            l10n,
                                            focused,
                                            confCalls.length,
                                          ),
                                    style: context.textTheme.labelLarge?.copyWith(
                                      color: focused.isHeld
                                          ? tokens.onStatusWarningContainer
                                          : tokens.onStatusOnlineContainer,
                                      fontFeatures:
                                          MaterialSipTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: ShapeDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    shape: const StadiumBorder(),
                                  ),
                                  child: Text(
                                    focused.codec,
                                    style: context.textTheme.labelSmall?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontFeatures:
                                          MaterialSipTheme.tabularFigures,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            // Conference participant chips with Split action
                            if (inConference) ...[
                              const SizedBox(height: 14),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                alignment: WrapAlignment.center,
                                children: [
                                  for (final member in confCalls)
                                    InputChip(
                                      label: Text(member.displayTitle),
                                      deleteIcon: const Icon(
                                        Icons.call_split_rounded,
                                        size: 16,
                                      ),
                                      deleteButtonTooltipMessage:
                                          l10n.actionSplitCall,
                                      onDeleted: () => widget.controller
                                          .splitFromConference(member.callId),
                                    ),
                                ],
                              ),
                            ],

                            // Live audio meters
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Icon(
                                  focused.isMuted
                                      ? Icons.mic_off_rounded
                                      : Icons.mic_rounded,
                                  size: 16,
                                  color: focused.isMuted
                                      ? scheme.error
                                      : scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: AudioLevelBar(
                                    level: focused.isMuted ? 0 : snap.inputLevel,
                                    color: scheme.primary,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Icon(
                                  Icons.volume_up_rounded,
                                  size: 16,
                                  color: scheme.onSurfaceVariant,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: AudioLevelBar(
                                    level: snap.outputLevel,
                                    color: scheme.tertiary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 16),

                      // Expressive 2x3 shape-morphing call controls grid
                      if (!_showKeypad)
                        GridView.count(
                          crossAxisCount: 3,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.08,
                          children: [
                            ExpressiveToggleControl(
                              icon: Icons.mic_none_rounded,
                              activeIcon: Icons.mic_off_rounded,
                              label: focused.isMuted
                                  ? l10n.actionUnmute
                                  : l10n.actionMute,
                              isActive: focused.isMuted,
                              isDestructiveActive: true,
                              onPressed: () =>
                                  widget.controller.toggleMute(focused.callId),
                            ),
                            ExpressiveToggleControl(
                              icon: Icons.pause_rounded,
                              activeIcon: Icons.play_arrow_rounded,
                              label: focused.isHeld
                                  ? l10n.actionResume
                                  : l10n.actionHold,
                              isActive: focused.isHeld,
                              enabled: focused.isConnected,
                              onPressed: () =>
                                  widget.controller.toggleHold(focused.callId),
                            ),
                            ExpressiveToggleControl(
                              icon: Icons.dialpad_rounded,
                              label: l10n.actionKeypad,
                              isActive: _showKeypad,
                              onPressed: () => setState(() => _showKeypad = true),
                            ),
                            ExpressiveToggleControl(
                              icon: Icons.phone_forwarded_rounded,
                              label: l10n.actionTransfer,
                              isActive: false,
                              enabled: focused.isConnected,
                              onPressed: () => _openTransferDialog(
                                context,
                                focused,
                                otherCalls,
                              ),
                            ),
                            ExpressiveToggleControl(
                              icon: connectedCount >= 2 && !inConference
                                  ? Icons.call_merge_rounded
                                  : Icons.groups_outlined,
                              activeIcon: Icons.groups_rounded,
                              label: connectedCount >= 2 && !inConference
                                  ? l10n.actionMergeCalls
                                  : l10n.actionConference,
                              isActive: inConference,
                              enabled: focused.isConnected,
                              onPressed: () async {
                                if (connectedCount >= 2 && !inConference) {
                                  await widget.controller.mergeConference();
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content:
                                            Text(l10n.snackbarConferenceMerged),
                                      ),
                                    );
                                  }
                                } else {
                                  await _openAddCallDialog(context);
                                }
                              },
                            ),
                            ExpressiveToggleControl(
                              icon: Icons.radio_button_checked_rounded,
                              activeIcon: Icons.stop_rounded,
                              label: focused.isRecording
                                  ? l10n.actionStopRecord
                                  : l10n.actionRecord,
                              isActive: focused.isRecording,
                              isDestructiveActive: true,
                              enabled: focused.isConnected,
                              onPressed: () async {
                                final wasRecording = focused.isRecording;
                                final path = await widget.controller
                                    .toggleRecording(focused.callId);
                                if (!context.mounted) return;
                                if (!wasRecording && path != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content:
                                          Text(l10n.snackbarRecordingStarted),
                                    ),
                                  );
                                } else if (wasRecording && path != null) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        l10n.snackbarRecordingSaved(path),
                                      ),
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        )
                      else
                        // Inline DTMF keypad
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: ShapeDecoration(
                            color: scheme.surfaceContainerLow,
                            shape: RoundedSuperellipseBorder(
                              borderRadius:
                                  BorderRadius.circular(tokens.radiusLg),
                            ),
                          ),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      _dtmfHistory.isEmpty
                                          ? 'DTMF'
                                          : _dtmfHistory,
                                      style: context.textTheme.titleLarge
                                          ?.copyWith(
                                        fontFeatures:
                                            MaterialSipTheme.tabularFigures,
                                        color: _dtmfHistory.isEmpty
                                            ? scheme.onSurfaceVariant
                                            : scheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        setState(() => _showKeypad = false),
                                    child: Text(l10n.actionClose),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              GridView.count(
                                crossAxisCount: 3,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                mainAxisSpacing: 8,
                                crossAxisSpacing: 8,
                                childAspectRatio: 2.1,
                                children: [
                                  for (final d in _dtmfKeys)
                                    ExpressiveDialKey(
                                      digit: d,
                                      onPressed: () {
                                        setState(() => _dtmfHistory += d);
                                        widget.controller
                                            .sendDtmf(focused.callId, d);
                                      },
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Prominent destructive End Call action (expressive rounded-rect contrast)
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.error,
                  foregroundColor: scheme.onError,
                  minimumSize: const Size(0, 60),
                  textStyle: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(tokens.radiusLg),
                  ),
                ),
                onPressed: () => widget.controller.hangupCall(focused.callId),
                icon: const Icon(Icons.call_end_rounded, size: 26),
                label: Text(l10n.actionHangup),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
