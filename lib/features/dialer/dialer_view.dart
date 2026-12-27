import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';
import '../common/expressive_widgets.dart';

/// Expressive Material 3 Dialer with keyboard support, live contact lookup,
/// tactile shape-morphing keypad, and an Expanded supporting pane for audio
/// levels, favorites, and Demo simulator triggers.
class DialerView extends StatefulWidget {
  const DialerView({
    super.key,
    required this.controller,
    required this.isExpanded,
  });

  final AppController controller;
  final bool isExpanded;

  @override
  State<DialerView> createState() => _DialerViewState();
}

class _DialerViewState extends State<DialerView> {
  late final TextEditingController _inputController;
  final FocusNode _inputFocusNode = FocusNode();
  final FocusNode _keyboardFocusNode = FocusNode(skipTraversal: true);

  static const _keys = [
    ('1', ''),
    ('2', 'ABC'),
    ('3', 'DEF'),
    ('4', 'GHI'),
    ('5', 'JKL'),
    ('6', 'MNO'),
    ('7', 'PQRS'),
    ('8', 'TUV'),
    ('9', 'WXYZ'),
    ('*', ''),
    ('0', '+'),
    ('#', ''),
  ];

  @override
  void initState() {
    super.initState();
    _inputController = TextEditingController(text: widget.controller.dialInput);
    widget.controller.addListener(_syncFromController);
  }

  @override
  void didUpdateWidget(covariant DialerView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_syncFromController);
      widget.controller.addListener(_syncFromController);
      _syncFromController();
    }
  }

  void _syncFromController() {
    if (_inputController.text != widget.controller.dialInput) {
      _inputController.value = TextEditingValue(
        text: widget.controller.dialInput,
        selection: TextSelection.collapsed(
          offset: widget.controller.dialInput.length,
        ),
      );
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_syncFromController);
    _inputController.dispose();
    _inputFocusNode.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _handleKeyEvent(KeyEvent event) {
    if (event is! KeyDownEvent) {
      return;
    }
    if (_inputFocusNode.hasFocus) {
      return;
    }
    final char = event.character;
    if (char != null && RegExp(r'^[0-9*#+]$').hasMatch(char)) {
      widget.controller.appendDialChar(char);
    } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
      widget.controller.backspaceDialInput();
    } else if (event.logicalKey == LogicalKeyboardKey.enter ||
        event.logicalKey == LogicalKeyboardKey.numpadEnter) {
      _triggerCall();
    }
  }

  Future<void> _triggerCall() async {
    final text = widget.controller.dialInput.trim();
    if (text.isNotEmpty) {
      await widget.controller.dial(text);
    } else {
      await widget.controller.redialLast();
    }
  }

  List<Contact> _matchingContacts(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      return const [];
    }
    return widget.controller.contacts
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.number.toLowerCase().contains(q),
        )
        .take(3)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final mainDialPane = _buildDialPane(context);

    if (!widget.isExpanded) {
      return KeyboardListener(
        focusNode: _keyboardFocusNode,
        onKeyEvent: _handleKeyEvent,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: mainDialPane,
          ),
        ),
      );
    }

    return KeyboardListener(
      focusNode: _keyboardFocusNode,
      onKeyEvent: _handleKeyEvent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 5,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: mainDialPane,
              ),
            ),
          ),
          const VerticalDivider(width: 1),
          Expanded(
            flex: 4,
            child: _SupportingDialPane(controller: widget.controller),
          ),
        ],
      ),
    );
  }

  Widget _buildDialPane(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final tokens = context.sipTokens;
    final query = widget.controller.dialInput;
    final matches = _matchingContacts(query);
    final hasLastCall = widget.controller.callLogs.isNotEmpty;

    return LayoutBuilder(
      builder: (context, paneConstraints) {
        final narrow = paneConstraints.maxWidth < 375;
        final short = paneConstraints.maxHeight < 460;
        final hPad = narrow ? 14.0 : 20.0;
        final vGap = short ? 10.0 : 14.0;
        final ctaHeight = short ? 52.0 : 58.0;

        return Padding(
          padding: EdgeInsets.fromLTRB(hPad, 4, hPad, short ? 10 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Expressive number display container (vertically centered)
              Container(
                constraints: BoxConstraints(minHeight: short ? 54 : 62),
                padding: EdgeInsets.fromLTRB(
                  query.isNotEmpty ? 48 : 16,
                  4,
                  query.isNotEmpty ? 4 : 16,
                  4,
                ),
                decoration: ShapeDecoration(
                  color: scheme.surfaceContainerLow,
                  shape: RoundedSuperellipseBorder(
                    borderRadius: BorderRadius.circular(tokens.radiusLg),
                    side: BorderSide(color: scheme.outlineVariant),
                  ),
                ),
                alignment: Alignment.center,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _inputController,
                        focusNode: _inputFocusNode,
                        textAlign: TextAlign.center,
                        textAlignVertical: TextAlignVertical.center,
                        style: (query.isEmpty
                                ? context.textTheme.titleMedium
                                : context.textTheme.headlineMedium)
                            ?.copyWith(
                          fontFeatures: MaterialSipTheme.tabularFigures,
                          letterSpacing: query.isEmpty ? 0.1 : 0.6,
                          height: 1.2,
                        ),
                        decoration: InputDecoration(
                          hintText: l10n.dialPlaceholder,
                          hintStyle: context.textTheme.titleMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.2,
                          ),
                          filled: false,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          isDense: true,
                          contentPadding:
                              const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onChanged: widget.controller.setDialInput,
                        onSubmitted: (_) => _triggerCall(),
                      ),
                    ),
                    if (query.isNotEmpty)
                      IconButton(
                        tooltip: l10n.actionBackspace,
                        onPressed: widget.controller.backspaceDialInput,
                        onLongPress: widget.controller.clearDialInput,
                        icon: const Icon(Icons.backspace_outlined),
                      ),
                  ],
                ),
              ),

              // Instant matching contact suggestion pills
              if (matches.isNotEmpty) ...[
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: matches.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final contact = matches[index];
                      return ActionChip(
                        avatar: CircleAvatar(
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                          child: Text(
                            avatarInitials(contact.name),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ),
                        label: Text('${contact.name} · ${contact.number}'),
                        onPressed: () => widget.controller.dial(
                          contact.number,
                          displayName: contact.name,
                        ),
                      );
                    },
                  ),
                ),
              ],

              SizedBox(height: vGap),

              // Expressive 3x4 keypad that adapts gracefully down to minimum window height
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final availH = constraints.maxHeight;
                    final rowGap = availH < 210 ? 6.0 : (availH < 270 ? 8.0 : 12.0);
                    final colGap = narrow ? 8.0 : 12.0;
                    final maxGridHeight = availH.clamp(0.0, 340.0);
                    final rowHeight =
                        ((maxGridHeight - rowGap * 3) / 4).clamp(36.0, 76.0);
                    final totalHeight = rowHeight * 4 + rowGap * 3;
                    return Center(
                      child: SizedBox(
                        height: totalHeight <= availH ? totalHeight : availH,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var row = 0; row < 4; row++) ...[
                              if (row > 0) SizedBox(height: rowGap),
                              Expanded(
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(maxHeight: rowHeight),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (var col = 0; col < 3; col++) ...[
                                        if (col > 0) SizedBox(width: colGap),
                                        Expanded(
                                          child: ExpressiveDialKey(
                                            digit: _keys[row * 3 + col].$1,
                                            letters: _keys[row * 3 + col].$2,
                                            onPressed: () => widget.controller
                                                .appendDialChar(
                                              _keys[row * 3 + col].$1,
                                            ),
                                            onLongPress:
                                                _keys[row * 3 + col].$1 == '0'
                                                    ? () => widget.controller
                                                        .appendDialChar('+')
                                                    : null,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              SizedBox(height: vGap),

              // Primary expressive Call CTA + adaptive Redial button (never breaks single words)
              Row(
                children: [
                  if (query.isEmpty && hasLastCall) ...[
                    if (narrow)
                      Tooltip(
                        message: l10n.actionRedial,
                        child: IconButton.filledTonal(
                          style: IconButton.styleFrom(
                            minimumSize: Size(ctaHeight, ctaHeight),
                            shape: RoundedSuperellipseBorder(
                              borderRadius:
                                  BorderRadius.circular(tokens.radiusLg),
                            ),
                          ),
                          onPressed: widget.controller.redialLast,
                          icon: const Icon(Icons.replay_rounded),
                        ),
                      )
                    else
                      FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          minimumSize: Size(56, ctaHeight),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(tokens.radiusLg),
                          ),
                        ),
                        onPressed: widget.controller.redialLast,
                        icon: const Icon(Icons.replay_rounded),
                        label: Text(
                          l10n.actionRedial,
                          maxLines: 1,
                          softWrap: false,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.callAccept,
                        foregroundColor: tokens.onCallAccept,
                        minimumSize: Size(0, ctaHeight),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        textStyle: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        shape: const StadiumBorder(),
                      ),
                      onPressed:
                          (query.isNotEmpty || hasLastCall) ? _triggerCall : null,
                      icon: const Icon(Icons.call_rounded, size: 22),
                      label: Text(
                        l10n.actionCall,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),

              if (!widget.isExpanded) ...[
                SizedBox(height: short ? 8 : 12),
                _CompactAudioSliders(controller: widget.controller),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _CompactAudioSliders extends StatelessWidget {
  const _CompactAudioSliders({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final snap = controller.snapshot;

    return SliderTheme(
      data: SliderTheme.of(context).copyWith(
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
        trackHeight: 4,
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: ShapeDecoration(
          color: scheme.surfaceContainerLow,
          shape: RoundedSuperellipseBorder(
            borderRadius: BorderRadius.circular(context.sipTokens.radiusMd),
          ),
        ),
        child: Row(
          children: [
            Tooltip(
              message: l10n.audioSpeaker,
              child: Icon(
                Icons.volume_up_outlined,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ),
            Expanded(
              child: Slider(
                value: snap.speakerVolume,
                onChanged: controller.setSpeakerVolume,
              ),
            ),
            const SizedBox(width: 4),
            Tooltip(
              message: l10n.audioMicrophone,
              child: Icon(
                Icons.mic_none_rounded,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ),
            Expanded(
              child: Slider(
                value: snap.micVolume,
                onChanged: controller.setMicVolume,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SupportingDialPane extends StatelessWidget {
  const _SupportingDialPane({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final snap = controller.snapshot;
    final favorites =
        controller.contacts.where((c) => c.isFavorite).take(6).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Audio quick mixer card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
                trackHeight: 4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.callAudioQuickControls,
                    style: context.textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.volume_up_outlined,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.audioSpeaker,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        '${(snap.speakerVolume * 100).round()}%',
                        style: context.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: MaterialSipTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: snap.speakerVolume,
                    onChanged: controller.setSpeakerVolume,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(
                        Icons.mic_none_rounded,
                        size: 18,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.audioMicrophone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.bodyMedium,
                        ),
                      ),
                      Text(
                        '${(snap.micVolume * 100).round()}%',
                        style: context.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: MaterialSipTheme.tabularFigures,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: snap.micVolume,
                    onChanged: controller.setMicVolume,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Quick favorites (when present)
        if (favorites.isNotEmpty) ...[
          Text(
            l10n.contactsFavorite,
            style: context.textTheme.titleSmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                for (var i = 0; i < favorites.length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primaryContainer,
                      foregroundColor: scheme.onPrimaryContainer,
                      child: Text(avatarInitials(favorites[i].name)),
                    ),
                    title: Text(
                      favorites[i].name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(
                      favorites[i].number,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFeatures: MaterialSipTheme.tabularFigures,
                      ),
                    ),
                    trailing: IconButton(
                      tooltip: l10n.actionCall,
                      onPressed: () => controller.dial(
                        favorites[i].number,
                        displayName: favorites[i].name,
                      ),
                      icon: Icon(
                        Icons.call_rounded,
                        color: context.sipTokens.callAccept,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Demo simulator helper card when running in Demo mode
        if (snap.isDemoMode)
          Card(
            color: scheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.science_outlined,
                        color: scheme.onTertiaryContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.demoPanelTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textTheme.titleMedium?.copyWith(
                            color: scheme.onTertiaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    l10n.demoModeSubtitle,
                    style: context.textTheme.bodySmall?.copyWith(
                      color: scheme.onTertiaryContainer.withValues(alpha: 0.85),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilledButton.tonalIcon(
                        onPressed: () =>
                            controller.demoEngine?.simulateIncomingCall(),
                        icon: const Icon(Icons.call_received_rounded, size: 18),
                        label: Text(l10n.demoIncomingCall),
                      ),
                      OutlinedButton.icon(
                        onPressed: () =>
                            controller.demoEngine?.simulateRegistrationError(),
                        icon: const Icon(Icons.error_outline_rounded, size: 18),
                        label: Text(l10n.demoTriggerRegError),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
