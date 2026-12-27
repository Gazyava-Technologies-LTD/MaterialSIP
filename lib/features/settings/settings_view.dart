import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';
import '../accounts/accounts_sheet.dart';

/// Calm, structured Settings screen keeping readable width and progressive
/// organization across Accounts, Engine, Material You, Audio, Recording, Network, and Tray.
class SettingsView extends StatefulWidget {
  const SettingsView({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  late final TextEditingController _recFolderCtrl;
  late final TextEditingController _stunCtrl;

  static const _availableCodecs = [
    'opus/16000/1',
    'PCMA/8000/1',
    'PCMU/8000/1',
    'G722/16000/1',
  ];

  @override
  void initState() {
    super.initState();
    _recFolderCtrl =
        TextEditingController(text: widget.controller.settings.recordingFolder);
    _stunCtrl =
        TextEditingController(text: widget.controller.settings.stunServer);
  }

  @override
  void dispose() {
    _recFolderCtrl.dispose();
    _stunCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final settings = widget.controller.settings;
    final snap = widget.controller.snapshot;

    final inputs = snap.audioDevices.where((d) => d.isInput).toList();
    final outputs = snap.audioDevices.where((d) => d.isOutput).toList();

    final isWindows = Platform.isWindows;
    final isDesktop = Platform.isWindows || Platform.isLinux;
    final showSeedSwatches = !isWindows || !settings.useWindowsAccent;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 740),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final narrow = constraints.maxWidth < 430;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                narrow ? 14 : 20,
                8,
                narrow ? 14 : 20,
                28,
              ),
              children: [
            // 1. SIP Accounts
            _SectionHeader(title: l10n.settingsSectionAccounts),
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: scheme.primaryContainer,
                  foregroundColor: scheme.onPrimaryContainer,
                  child: const Icon(Icons.manage_accounts_rounded),
                ),
                title: Text(
                  l10n.accountsTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(
                  widget.controller.activeAccount?.title ??
                      l10n.accountsEmptyTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () =>
                    showAccountsManagerSheet(context, widget.controller),
              ),
            ),

            const SizedBox(height: 20),

            // 2. Telephony engine (PJSIP Native vs Demo Simulator)
            _SectionHeader(title: l10n.settingsSectionEngine),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.settingsEngineMode,
                      style: context.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<SipEngineMode>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        ButtonSegment(
                          value: SipEngineMode.pjsip,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.settingsEnginePjsip,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                          icon: narrow
                              ? null
                              : const Icon(Icons.dns_outlined, size: 18),
                        ),
                        ButtonSegment(
                          value: SipEngineMode.demo,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.settingsEngineDemo,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                          icon: narrow
                              ? null
                              : const Icon(Icons.science_outlined, size: 18),
                        ),
                      ],
                      selected: {settings.engineMode},
                      onSelectionChanged: (sel) =>
                          widget.controller.updateSettings(
                        settings.copyWith(engineMode: sel.first),
                      ),
                    ),
                    if (settings.engineMode == SipEngineMode.pjsip &&
                        !widget.controller.isNativePjsipAvailable) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: ShapeDecoration(
                          color: scheme.errorContainer,
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.circular(
                              context.sipTokens.radiusSm,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.info_outline_rounded,
                              color: scheme.onErrorContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.settingsEnginePjsipMissing,
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: scheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (settings.engineMode == SipEngineMode.demo) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.tonalIcon(
                            onPressed: () => widget.controller.demoEngine
                                ?.simulateIncomingCall(),
                            icon: const Icon(Icons.call_received_rounded,
                                size: 18),
                            label: Text(l10n.demoIncomingCall),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => widget.controller.demoEngine
                                ?.simulateRegistrationError(),
                            icon:
                                const Icon(Icons.warning_amber_rounded, size: 18),
                            label: Text(l10n.demoTriggerRegError),
                          ),
                          OutlinedButton.icon(
                            onPressed: () =>
                                widget.controller.demoEngine?.restoreOnline(),
                            icon: const Icon(Icons.check_circle_outline,
                                size: 18),
                            label: Text(l10n.demoRestoreOnline),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 3. Appearance & Material You
            _SectionHeader(title: l10n.settingsSectionAppearance),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.settingsThemeMode,
                      style: context.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      style: SegmentedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        visualDensity: VisualDensity.compact,
                      ),
                      segments: [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.settingsThemeSystem,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                          icon: narrow
                              ? null
                              : const Icon(Icons.brightness_auto_outlined,
                                  size: 18),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.settingsThemeLight,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                          icon: narrow
                              ? null
                              : const Icon(Icons.light_mode_outlined, size: 18),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              l10n.settingsThemeDark,
                              maxLines: 1,
                              softWrap: false,
                            ),
                          ),
                          icon: narrow
                              ? null
                              : const Icon(Icons.dark_mode_outlined, size: 18),
                        ),
                      ],
                      selected: {settings.themeMode},
                      onSelectionChanged: (sel) =>
                          widget.controller.updateSettings(
                        settings.copyWith(themeMode: sel.first),
                      ),
                    ),
                    if (isWindows) ...[
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.settingsUseWindowsAccent),
                        secondary: widget.controller.windowsAccentColor != null
                            ? Container(
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: widget.controller.windowsAccentColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: scheme.outline),
                                ),
                              )
                            : null,
                        value: settings.useWindowsAccent,
                        onChanged: (v) => widget.controller.updateSettings(
                          settings.copyWith(useWindowsAccent: v),
                        ),
                      ),
                    ],
                    if (showSeedSwatches) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final swatch in MaterialSipSeeds.presets)
                            Semantics(
                              button: true,
                              selected: settings.manualSeedColorValue ==
                                  swatch.toARGB32(),
                              label: 'Seed color',
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: () => widget.controller.updateSettings(
                                  settings.copyWith(
                                    manualSeedColorValue: swatch.toARGB32(),
                                  ),
                                ),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: swatch,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: settings.manualSeedColorValue ==
                                              swatch.toARGB32()
                                          ? scheme.onSurface
                                          : scheme.outlineVariant,
                                      width: settings.manualSeedColorValue ==
                                              swatch.toARGB32()
                                          ? 3
                                          : 1,
                                    ),
                                  ),
                                  child: settings.manualSeedColorValue ==
                                          swatch.toARGB32()
                                      ? const Icon(
                                          Icons.check_rounded,
                                          color: Colors.white,
                                          size: 20,
                                        )
                                      : null,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    Text(
                      l10n.settingsColorVariant,
                      style: context.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in [
                          (
                            DynamicSchemeVariant.expressive,
                            l10n.settingsVariantExpressive
                          ),
                          (
                            DynamicSchemeVariant.vibrant,
                            l10n.settingsVariantVibrant
                          ),
                          (
                            DynamicSchemeVariant.tonalSpot,
                            l10n.settingsVariantTonal
                          ),
                          (
                            DynamicSchemeVariant.fidelity,
                            l10n.settingsVariantFidelity
                          ),
                        ])
                          ChoiceChip(
                            selected: settings.colorVariant == entry.$1,
                            label: Text(entry.$2),
                            onSelected: (_) => widget.controller.updateSettings(
                              settings.copyWith(colorVariant: entry.$1),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String?>(
                      isExpanded: true,
                      initialValue: settings.localeCode,
                      decoration: InputDecoration(
                        labelText: l10n.settingsLanguage,
                        prefixIcon: const Icon(Icons.translate_rounded),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: null,
                          child: Text(
                            l10n.settingsLanguageSystem,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        DropdownMenuItem(
                          value: 'ru',
                          child: Text(l10n.settingsLanguageRu),
                        ),
                        DropdownMenuItem(
                          value: 'en',
                          child: Text(l10n.settingsLanguageEn),
                        ),
                        DropdownMenuItem(
                          value: 'lv',
                          child: Text(l10n.settingsLanguageLv),
                        ),
                      ],
                      onChanged: (code) => widget.controller.updateSettings(
                        code == null
                            ? settings.copyWith(clearLocaleCode: true)
                            : settings.copyWith(localeCode: code),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 4. Audio & Codecs
            _SectionHeader(title: l10n.settingsSectionAudio),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (outputs.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: outputs.any(
                          (d) => d.id == settings.audioOutputDeviceId,
                        )
                            ? settings.audioOutputDeviceId
                            : outputs.first.id,
                        decoration: InputDecoration(
                          labelText: l10n.audioOutputDevice,
                        ),
                        items: outputs
                            .map(
                              (d) => DropdownMenuItem(
                                value: d.id,
                                child: Text(
                                  d.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          if (id != null) {
                            widget.controller.updateSettings(
                              settings.copyWith(audioOutputDeviceId: id),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: outputs.any(
                          (d) => d.id == settings.audioRingDeviceId,
                        )
                            ? settings.audioRingDeviceId
                            : outputs.first.id,
                        decoration: InputDecoration(
                          labelText: l10n.audioRingDevice,
                        ),
                        items: outputs
                            .map(
                              (d) => DropdownMenuItem(
                                value: d.id,
                                child: Text(
                                  d.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          if (id != null) {
                            widget.controller.updateSettings(
                              settings.copyWith(audioRingDeviceId: id),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    if (inputs.isNotEmpty) ...[
                      DropdownButtonFormField<String>(
                        isExpanded: true,
                        initialValue: inputs.any(
                          (d) => d.id == settings.audioInputDeviceId,
                        )
                            ? settings.audioInputDeviceId
                            : inputs.first.id,
                        decoration: InputDecoration(
                          labelText: l10n.audioInputDevice,
                        ),
                        items: inputs
                            .map(
                              (d) => DropdownMenuItem(
                                value: d.id,
                                child: Text(
                                  d.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (id) {
                          if (id != null) {
                            widget.controller.updateSettings(
                              settings.copyWith(audioInputDeviceId: id),
                            );
                          }
                        },
                      ),
                      const SizedBox(height: 12),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.audioMicBoost),
                      value: settings.micBoost,
                      onChanged: (v) => widget.controller
                          .updateSettings(settings.copyWith(micBoost: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.settingsEc),
                      value: settings.ecEnabled,
                      onChanged: (v) => widget.controller
                          .updateSettings(settings.copyWith(ecEnabled: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.settingsVad),
                      value: settings.vadEnabled,
                      onChanged: (v) => widget.controller
                          .updateSettings(settings.copyWith(vadEnabled: v)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.settingsCodecs,
                      style: context.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final codec in _availableCodecs)
                          FilterChip(
                            visualDensity: VisualDensity.compact,
                            labelPadding:
                                const EdgeInsets.symmetric(horizontal: 4),
                            selected: settings.enabledCodecs.contains(codec),
                            label: Text(codec.split('/').first),
                            onSelected: (enabled) {
                              final next =
                                  List<String>.from(settings.enabledCodecs);
                              if (enabled && !next.contains(codec)) {
                                next.add(codec);
                              } else if (!enabled && next.length > 1) {
                                next.remove(codec);
                              }
                              widget.controller.updateSettings(
                                settings.copyWith(enabledCodecs: next),
                              );
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 5. Call recording
            _SectionHeader(title: l10n.settingsSectionRecording),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      l10n.settingsRecordingFormat,
                      style: context.textTheme.labelLarge,
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<RecordingFormat>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: RecordingFormat.wav,
                          label: Text('WAV'),
                        ),
                        ButtonSegment(
                          value: RecordingFormat.mp3,
                          label: Text('MP3'),
                        ),
                      ],
                      selected: {settings.recordingFormat},
                      onSelectionChanged: (sel) =>
                          widget.controller.updateSettings(
                        settings.copyWith(recordingFormat: sel.first),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _recFolderCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.settingsRecordingFolder,
                        hintText: isWindows
                            ? r'C:\Users\...\Recordings'
                            : (Platform.isAndroid
                                ? '/sdcard/Music/MaterialSIP'
                                : '~/Music/MaterialSIP'),
                      ),
                      onChanged: (v) => widget.controller.updateSettings(
                        settings.copyWith(recordingFolder: v.trim()),
                      ),
                      onSubmitted: (v) => widget.controller.updateSettings(
                        settings.copyWith(recordingFolder: v.trim()),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.settingsAutoRecording),
                      value: settings.autoRecording,
                      onChanged: (v) => widget.controller
                          .updateSettings(settings.copyWith(autoRecording: v)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // 6. Network & SIP
            _SectionHeader(title: l10n.settingsSectionNetwork),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.settingsEnableStun),
                      value: settings.enableStun,
                      onChanged: (v) => widget.controller
                          .updateSettings(settings.copyWith(enableStun: v)),
                    ),
                    if (settings.enableStun) ...[
                      const SizedBox(height: 8),
                      TextField(
                        controller: _stunCtrl,
                        decoration: InputDecoration(
                          labelText: l10n.settingsStunServer,
                        ),
                        onChanged: (v) => widget.controller.updateSettings(
                          settings.copyWith(stunServer: v.trim()),
                        ),
                        onSubmitted: (v) => widget.controller.updateSettings(
                          settings.copyWith(stunServer: v.trim()),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (isDesktop) ...[
              const SizedBox(height: 20),

              // 7. Window & Tray (desktop only)
              _SectionHeader(title: l10n.settingsSectionBehavior),
              Card(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.settingsMinimizeToTray),
                        value: settings.minimizeToTray,
                        onChanged: (v) => widget.controller.updateSettings(
                          settings.copyWith(minimizeToTray: v),
                        ),
                      ),
                      const Divider(),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.settingsAlwaysOnTop),
                        value: settings.alwaysOnTop,
                        onChanged: (v) => widget.controller.updateSettings(
                          settings.copyWith(alwaysOnTop: v),
                        ),
                      ),
                      if (isWindows) ...[
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.settingsIncomingPopup),
                          value: settings.incomingPopupEnabled,
                          onChanged: (v) => widget.controller.updateSettings(
                            settings.copyWith(incomingPopupEnabled: v),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        );
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: context.textTheme.titleSmall?.copyWith(
          color: context.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
