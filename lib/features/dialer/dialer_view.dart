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
        focusNode: FocusNode(skipTraversal: true),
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
      focusNode: FocusNode(skipTraversal: true),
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

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Expressive number display container
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            decoration: ShapeDecoration(
              color: scheme.surfaceContainerLow,
              shape: RoundedSuperellipseBorder(
                borderRadius: BorderRadius.circular(tokens.radiusLg),
                side: BorderSide(color: scheme.outlineVariant),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    focusNode: _inputFocusNode,
                    textAlign: TextAlign.center,
                    textAlignVertical: TextAlignVertical.center,
                    style: context.textTheme.headlineMedium?.copyWith(
                      fontFeatures: MaterialSipTheme.tabularFigures,
                      letterSpacing: 0.6,
                    ),
                    decoration: InputDecoration(
                      hintText: l10n.dialPlaceholder,
                      hintStyle: context.textTheme.titleMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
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
              height: 40,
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

          const SizedBox(height: 16),

          // Expressive 3x4 keypad
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxGridHeight = constraints.maxHeight.clamp(220.0, 340.0);
                final rowHeight = (maxGridHeight - 36) / 4;
                return Center(
                  child: SizedBox(
                    height: maxGridHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var row = 0; row < 4; row++) ...[
                          if (row > 0) const SizedBox(height: 12),
                          SizedBox(
                            height: rowHeight.clamp(52.0, 76.0),
                            child: Row(
                              children: [
                                for (var col = 0; col < 3; col++) ...[
                                  if (col > 0) const SizedBox(width: 12),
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
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Primary expressive Call CTA + optional Redial tonal icon button
          Row(
            children: [
              if (query.isEmpty && hasLastCall) ...[
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(56, 60),
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.circular(tokens.radiusLg),
                    ),
                  ),
                  onPressed: widget.controller.redialLast,
                  icon: const Icon(Icons.replay_rounded),
                  label: Text(l10n.actionRedial),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.callAccept,
                    foregroundColor: tokens.onCallAccept,
                    minimumSize: const Size(0, 60),
                    textStyle: context.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    shape: const StadiumBorder(),
                  ),
                  onPressed:
                      (query.isNotEmpty || hasLastCall) ? _triggerCall : null,
                  icon: const Icon(Icons.call_rounded, size: 24),
                  label: Text(l10n.actionCall),
                ),
              ),
            ],
          ),

          if (!widget.isExpanded) ...[
            const SizedBox(height: 12),
            _CompactAudioSliders(controller: widget.controller),
          ],
        ],
      ),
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

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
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
      padding: const EdgeInsets.all(20),
      children: [
        // Audio quick mixer card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 84,
                      child: Text(
                        l10n.audioSpeaker,
                        style: context.textTheme.bodyMedium,
                      ),
                    ),
                    Expanded(
                      child: Slider(
                        value: snap.speakerVolume,
                        onChanged: controller.setSpeakerVolume,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      Icons.mic_none_rounded,
                      size: 20,
                      color: scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 84,
                      child: Text(
                        l10n.audioMicrophone,
                        style: context.textTheme.bodyMedium,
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
              ],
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
                    title: Text(favorites[i].name),
                    subtitle: Text(
                      favorites[i].number,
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
                      Text(
                        l10n.demoPanelTitle,
                        style: context.textTheme.titleMedium?.copyWith(
                          color: scheme.onTertiaryContainer,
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
