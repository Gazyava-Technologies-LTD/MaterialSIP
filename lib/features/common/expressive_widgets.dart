import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';

String formatCallDuration(Duration duration) {
  final totalSeconds = duration.inSeconds < 0 ? 0 : duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final mm = minutes.toString().padLeft(2, '0');
  final ss = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '${hours.toString().padLeft(2, '0')}:$mm:$ss';
  }
  return '$mm:$ss';
}

String formatDurationSeconds(int seconds) =>
    formatCallDuration(Duration(seconds: seconds));

String avatarInitials(String nameOrNumber) {
  final trimmed = nameOrNumber.trim();
  if (trimmed.isEmpty) {
    return '?';
  }
  final parts = trimmed.split(RegExp(r'\s+'));
  if (parts.length >= 2 &&
      parts[0].isNotEmpty &&
      parts[1].isNotEmpty &&
      RegExp(r'[A-Za-zА-Яа-яЁёĀ-ž]').hasMatch(parts[0][0])) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  final first = trimmed.characters.first.toUpperCase();
  return first;
}

/// Tactile Material 3 Expressive dialpad key with shape morphing on press.
class ExpressiveDialKey extends StatefulWidget {
  const ExpressiveDialKey({
    super.key,
    required this.digit,
    this.letters = '',
    required this.onPressed,
    this.onLongPress,
  });

  final String digit;
  final String letters;
  final VoidCallback onPressed;
  final VoidCallback? onLongPress;

  @override
  State<ExpressiveDialKey> createState() => _ExpressiveDialKeyState();
}

class _ExpressiveDialKeyState extends State<ExpressiveDialKey> {
  bool _pressed = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final tokens = context.sipTokens;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final radius = _pressed
        ? tokens.dialKeyPressedRadius
        : (_hovered ? tokens.dialKeyRestRadius - 4 : tokens.dialKeyRestRadius);

    return Semantics(
      button: true,
      label: widget.letters.isEmpty
          ? widget.digit
          : '${widget.digit} ${widget.letters}',
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedContainer(
          duration: disableAnim ? Duration.zero : tokens.expressiveFast,
          curve: tokens.expressiveStandardCurve,
          decoration: ShapeDecoration(
            color: _pressed
                ? scheme.primaryContainer
                : (_hovered
                    ? scheme.surfaceContainerHighest
                    : scheme.surfaceContainerHigh),
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(radius),
            ),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              customBorder: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(radius),
              ),
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.onPressed,
              onLongPress: widget.onLongPress,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 36),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.digit,
                          style: context.textTheme.headlineSmall?.copyWith(
                            color: _pressed
                                ? scheme.onPrimaryContainer
                                : scheme.onSurface,
                            fontWeight: FontWeight.w700,
                            fontFeatures: MaterialSipTheme.tabularFigures,
                            height: 1.05,
                          ),
                        ),
                        if (widget.letters.isNotEmpty) ...[
                          const SizedBox(height: 1),
                          Text(
                            widget.letters,
                            style: context.textTheme.labelSmall?.copyWith(
                              color: _pressed
                                  ? scheme.onPrimaryContainer
                                  : scheme.onSurfaceVariant,
                              letterSpacing: 1.1,
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// M3 Expressive call control button that morphs from circular (inactive) to
/// squircle (active) with semantic color role contrast.
class ExpressiveToggleControl extends StatelessWidget {
  const ExpressiveToggleControl({
    super.key,
    required this.icon,
    this.activeIcon,
    required this.label,
    required this.isActive,
    required this.onPressed,
    this.isDestructiveActive = false,
    this.enabled = true,
  });

  final IconData icon;
  final IconData? activeIcon;
  final String label;
  final bool isActive;
  final VoidCallback? onPressed;
  final bool isDestructiveActive;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final tokens = context.sipTokens;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    final bgColor = !enabled
        ? scheme.surfaceContainerLow
        : isActive
            ? (isDestructiveActive
                ? scheme.errorContainer
                : scheme.primaryContainer)
            : scheme.surfaceContainerHighest;

    final fgColor = !enabled
        ? scheme.onSurface.withValues(alpha: 0.38)
        : isActive
            ? (isDestructiveActive
                ? scheme.onErrorContainer
                : scheme.onPrimaryContainer)
            : scheme.onSurface;

    final radius = isActive ? tokens.controlActiveRadius : 28.0;

    return Semantics(
      button: true,
      toggled: isActive,
      enabled: enabled,
      label: label,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AnimatedContainer(
            duration: disableAnim ? Duration.zero : tokens.expressiveMedium,
            curve: tokens.expressiveStandardCurve,
            width: 54,
            height: 54,
            decoration: ShapeDecoration(
              color: bgColor,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(radius),
              ),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                customBorder: RoundedSuperellipseBorder(
                  borderRadius: BorderRadius.circular(radius),
                ),
                onTap: enabled ? onPressed : null,
                child: Icon(
                  isActive ? (activeIcon ?? icon) : icon,
                  color: fgColor,
                  size: 24,
                ),
              ),
            ),
          ),
          MouseRegion(
            cursor: enabled && onPressed != null
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: enabled ? onPressed : null,
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.textTheme.labelSmall?.copyWith(
                    color: enabled
                        ? (isActive ? scheme.onSurface : scheme.onSurfaceVariant)
                        : scheme.onSurface.withValues(alpha: 0.38),
                    fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Calm, linear audio level meter using M3 semantic tokens.
class AudioLevelBar extends StatelessWidget {
  const AudioLevelBar({
    super.key,
    required this.level,
    required this.color,
  });

  final double level;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colorScheme;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Container(
        height: 8,
        color: scheme.surfaceContainerHighest,
        alignment: Alignment.centerLeft,
        child: AnimatedFractionallySizedBox(
          duration: disableAnim
              ? Duration.zero
              : const Duration(milliseconds: 70),
          widthFactor: level.clamp(0.0, 1.0),
          heightFactor: 1.0,
          child: SizedBox.expand(
            child: ColoredBox(color: color),
          ),
        ),
      ),
    );
  }
}

/// Signature live status capsule showing SIP registration state (icon + label + account)
/// and Demo badge, with one-click switcher to accounts or demo actions.
class AccountStatusCapsule extends StatelessWidget {
  const AccountStatusCapsule({
    super.key,
    required this.controller,
    required this.onTap,
  });

  final AppController controller;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final tokens = context.sipTokens;
    final snap = controller.snapshot;

    final (IconData icon, String statusLabel, Color bg, Color fg) =
        switch (snap.registrationStatus) {
      RegistrationStatus.registered => (
          Icons.check_circle_rounded,
          l10n.statusRegistered,
          tokens.statusOnlineContainer,
          tokens.onStatusOnlineContainer,
        ),
      RegistrationStatus.registering => (
          Icons.sync_rounded,
          l10n.statusRegistering,
          tokens.statusWarningContainer,
          tokens.onStatusWarningContainer,
        ),
      RegistrationStatus.error => (
          Icons.error_outline_rounded,
          snap.registrationCode > 0
              ? '${l10n.statusError} ${snap.registrationCode}'
              : l10n.statusError,
          scheme.errorContainer,
          scheme.onErrorContainer,
        ),
      RegistrationStatus.noAccount => (
          Icons.person_off_outlined,
          l10n.statusNoAccount,
          scheme.surfaceContainerHigh,
          scheme.onSurfaceVariant,
        ),
      RegistrationStatus.offline => (
          Icons.cloud_off_rounded,
          l10n.statusOffline,
          scheme.surfaceContainerHigh,
          scheme.onSurfaceVariant,
        ),
    };

    final accountTitle =
        snap.activeAccount?.title ?? controller.activeAccount?.title ?? statusLabel;

    return Semantics(
      button: true,
      label: '$accountTitle — $statusLabel',
      child: Material(
        color: bg,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 18, color: fg),
                const SizedBox(width: 8),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        accountTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelLarge?.copyWith(
                          color: fg,
                          height: 1.1,
                        ),
                      ),
                      Text(
                        statusLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.labelSmall?.copyWith(
                          color: fg.withValues(alpha: 0.85),
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
                if (snap.isDemoMode) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: ShapeDecoration(
                      color: scheme.tertiaryContainer,
                      shape: const StadiumBorder(),
                    ),
                    child: Text(
                      l10n.demoModeBadge,
                      style: context.textTheme.labelSmall?.copyWith(
                        color: scheme.onTertiaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded, size: 18, color: fg),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
