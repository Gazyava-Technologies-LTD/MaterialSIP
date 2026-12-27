import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';
import '../common/expressive_widgets.dart';

/// Expressive incoming call surface used both in the standalone Windows popup
/// window and as an in-app top overlay when popup mode is disabled.
class IncomingCallCard extends StatelessWidget {
  const IncomingCallCard({
    super.key,
    required this.call,
    required this.accountLabel,
    required this.onAnswer,
    required this.onDecline,
    this.onIgnore,
    this.compact = false,
  });

  final CallSession call;
  final String accountLabel;
  final VoidCallback onAnswer;
  final VoidCallback onDecline;
  final VoidCallback? onIgnore;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final tokens = context.sipTokens;

    return Material(
      color: scheme.surfaceContainerHigh,
      elevation: 6,
      shadowColor: scheme.shadow.withValues(alpha: 0.25),
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.circular(tokens.radiusXl),
        side: BorderSide(color: scheme.primary.withValues(alpha: 0.35), width: 1.5),
      ),
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: compact ? 48 : 56,
                  height: compact ? 48 : 56,
                  decoration: ShapeDecoration(
                    color: scheme.primaryContainer,
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusMd),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    avatarInitials(call.displayTitle),
                    style: context.textTheme.titleLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.ring_volume_rounded,
                            size: 16,
                            color: tokens.callAccept,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${l10n.callStateIncoming} · $accountLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.labelMedium?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        call.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: (compact
                                ? context.textTheme.titleLarge
                                : context.textTheme.headlineSmall)
                            ?.copyWith(
                          color: scheme.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (call.remoteName.isNotEmpty &&
                          call.remoteName != call.remoteNumber)
                        Text(
                          call.remoteNumber,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontFeatures: MaterialSipTheme.tabularFigures,
                          ),
                        ),
                    ],
                  ),
                ),
                if (onIgnore != null)
                  IconButton(
                    tooltip: l10n.actionIgnore,
                    onPressed: onIgnore,
                    icon: const Icon(Icons.notifications_off_outlined),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.errorContainer,
                      foregroundColor: scheme.onErrorContainer,
                      minimumSize: const Size(0, 50),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: RoundedSuperellipseBorder(
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                      ),
                    ),
                    onPressed: onDecline,
                    icon: const Icon(Icons.call_end_rounded, size: 20),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l10n.actionDecline,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.callAccept,
                      foregroundColor: tokens.onCallAccept,
                      minimumSize: const Size(0, 50),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: onAnswer,
                    icon: const Icon(Icons.call_rounded, size: 20),
                    label: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        l10n.actionAnswer,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
