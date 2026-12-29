import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';

/// Opens the multi-account switcher & management modal bottom sheet.
Future<void> showAccountsManagerSheet(
  BuildContext context,
  AppController controller,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: context.colorScheme.surfaceContainerLow,
    shape: RoundedSuperellipseBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.sipTokens.radiusXl),
      ),
    ),
    builder: (ctx) => _AccountsManagerSheet(controller: controller),
  );
}

class _AccountsManagerSheet extends StatelessWidget {
  const _AccountsManagerSheet({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final accounts = controller.accounts;
        final snap = controller.snapshot;

        final isShortWindow = MediaQuery.sizeOf(context).height < 640;

        return DraggableScrollableSheet(
          initialChildSize: isShortWindow ? 0.78 : 0.65,
          minChildSize: 0.4,
          maxChildSize: 0.92,
          expand: false,
          builder: (context, scrollController) {
            return LayoutBuilder(
              builder: (context, sheetConstraints) {
                final narrow = sheetConstraints.maxWidth < 390;
                return Padding(
                  padding: EdgeInsets.fromLTRB(
                    narrow ? 14 : 20,
                    12,
                    narrow ? 14 : 20,
                    16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 36,
                          height: 4,
                          decoration: BoxDecoration(
                            color: scheme.outlineVariant,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              l10n.accountsTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: narrow
                                  ? context.textTheme.titleLarge
                                  : context.textTheme.headlineSmall,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              padding: EdgeInsets.symmetric(
                                horizontal: narrow ? 12 : 16,
                                vertical: 10,
                              ),
                            ),
                            onPressed: () => showAccountEditorDialog(
                              context,
                              controller: controller,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: Text(
                              narrow ? l10n.actionAdd : l10n.accountsAdd,
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Expanded(
                        child: ListView(
                          controller: scrollController,
                          children: [
                            if (snap.isDemoMode) ...[
                              Card(
                                color: scheme.tertiaryContainer,
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.science_outlined,
                                            color: scheme.onTertiaryContainer,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              '${l10n.demoPanelTitle} · ${l10n.demoModeSubtitle}',
                                              style: context
                                                  .textTheme.labelLarge
                                                  ?.copyWith(
                                                color:
                                                    scheme.onTertiaryContainer,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 10),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          ActionChip(
                                            avatar: const Icon(
                                              Icons.call_received_rounded,
                                              size: 18,
                                            ),
                                            label: Text(l10n.demoIncomingCall),
                                            onPressed: () {
                                              Navigator.of(context).pop();
                                              controller.demoEngine
                                                  ?.simulateIncomingCall();
                                            },
                                          ),
                                          ActionChip(
                                            avatar: const Icon(
                                              Icons.warning_amber_rounded,
                                              size: 18,
                                            ),
                                            label:
                                                Text(l10n.demoTriggerRegError),
                                            onPressed: () {
                                              controller.demoEngine
                                                  ?.simulateRegistrationError();
                                            },
                                          ),
                                          ActionChip(
                                            avatar: const Icon(
                                              Icons.check_circle_outline,
                                              size: 18,
                                            ),
                                            label: Text(l10n.demoRestoreOnline),
                                            onPressed: () {
                                              controller.demoEngine
                                                  ?.restoreOnline();
                                            },
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (accounts.isEmpty)
                              Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.alternate_email_rounded,
                                      size: 40,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      l10n.accountsEmptyTitle,
                                      style: context.textTheme.titleMedium,
                                      textAlign: TextAlign.center,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      l10n.accountsEmptySubtitle,
                                      style: context.textTheme.bodyMedium
                                          ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              )
                            else
                              for (final account in accounts)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Material(
                                    color: account.isActive
                                        ? scheme.secondaryContainer
                                        : scheme.surfaceContainer,
                                    shape: RoundedSuperellipseBorder(
                                      borderRadius: BorderRadius.circular(
                                        context.sipTokens.radiusMd,
                                      ),
                                    ),
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.only(
                                        left: 14,
                                        right: 6,
                                        top: 2,
                                        bottom: 2,
                                      ),
                                      leading: Icon(
                                        account.isActive
                                            ? Icons
                                                .radio_button_checked_rounded
                                            : Icons
                                                .radio_button_unchecked_rounded,
                                        color: account.isActive
                                            ? scheme.onSecondaryContainer
                                            : scheme.onSurfaceVariant,
                                      ),
                                      title: Text(
                                        account.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.textTheme.titleMedium
                                            ?.copyWith(
                                          color: account.isActive
                                              ? scheme.onSecondaryContainer
                                              : scheme.onSurface,
                                        ),
                                      ),
                                      subtitle: Row(
                                        children: [
                                          Flexible(
                                            child: Text(
                                              account.sipUri,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            '· ${account.transport.name.toUpperCase()}',
                                            maxLines: 1,
                                            softWrap: false,
                                            style: context.textTheme.labelSmall
                                                ?.copyWith(
                                              color: account.isActive
                                                  ? scheme.onSecondaryContainer
                                                  : scheme.onSurfaceVariant,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                      onTap: () => controller
                                          .selectActiveAccount(account.id),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: l10n.actionEdit,
                                            icon:
                                                const Icon(Icons.edit_outlined),
                                            onPressed: () =>
                                                showAccountEditorDialog(
                                              context,
                                              controller: controller,
                                              existing: account,
                                            ),
                                          ),
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: l10n.actionDelete,
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                            onPressed: () =>
                                                _confirmDeleteAccount(
                                              context,
                                              controller,
                                              account,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

Future<void> _confirmDeleteAccount(
  BuildContext context,
  AppController controller,
  SipAccount account,
) async {
  final l10n = AppLocalizations.of(context);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l10n.accountsDeleteConfirmTitle),
      content: Text(l10n.accountsDeleteConfirmBody(account.title)),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: ctx.colorScheme.error,
            foregroundColor: ctx.colorScheme.onError,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(l10n.actionDelete),
        ),
      ],
    ),
  );
  if (confirmed == true) {
    await controller.deleteAccount(account.id);
  }
}

/// Dialog for creating or editing a SIP account with progressive disclosure of
/// MicroSIP-compatible advanced SIP options (transport, SRTP, ICE, dialplan, timers).
Future<void> showAccountEditorDialog(
  BuildContext context, {
  required AppController controller,
  SipAccount? existing,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => _AccountEditorDialog(
      controller: controller,
      existing: existing,
    ),
  );
}

class _AccountEditorDialog extends StatefulWidget {
  const _AccountEditorDialog({
    required this.controller,
    this.existing,
  });

  final AppController controller;
  final SipAccount? existing;

  @override
  State<_AccountEditorDialog> createState() => _AccountEditorDialogState();
}

class _AccountEditorDialogState extends State<_AccountEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _labelCtrl;
  late final TextEditingController _serverCtrl;
  late final TextEditingController _domainCtrl;
  late final TextEditingController _proxyCtrl;
  late final TextEditingController _usernameCtrl;
  late final TextEditingController _authIdCtrl;
  late final TextEditingController _passwordCtrl;
  late final TextEditingController _displayNameCtrl;
  late final TextEditingController _prefixCtrl;
  late final TextEditingController _dialPlanCtrl;
  late final TextEditingController _voicemailCtrl;
  late final TextEditingController _regRefreshCtrl;
  late final TextEditingController _keepAliveCtrl;

  late SipTransport _transport;
  late SrtpMode _srtp;
  late bool _ice;
  late bool _publishPresence;
  late bool _allowRewrite;
  late bool _disableSessionTimer;
  late bool _isActive;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    final a = widget.existing;
    _labelCtrl = TextEditingController(text: a?.label ?? '');
    _serverCtrl = TextEditingController(text: a?.server ?? '');
    _domainCtrl = TextEditingController(text: a?.domain ?? '');
    _proxyCtrl = TextEditingController(text: a?.proxy ?? '');
    _usernameCtrl = TextEditingController(text: a?.username ?? '');
    _authIdCtrl = TextEditingController(text: a?.authId ?? '');
    _passwordCtrl = TextEditingController(text: a?.password ?? '');
    _displayNameCtrl = TextEditingController(text: a?.displayName ?? '');
    _prefixCtrl = TextEditingController(text: a?.dialingPrefix ?? '');
    _dialPlanCtrl = TextEditingController(text: a?.dialPlan ?? '');
    _voicemailCtrl = TextEditingController(text: a?.voicemailNumber ?? '');
    _regRefreshCtrl = TextEditingController(
      text: (a?.registerRefreshSec ?? 300).toString(),
    );
    _keepAliveCtrl = TextEditingController(
      text: (a?.keepAliveSec ?? 15).toString(),
    );
    _transport = a?.transport ?? SipTransport.udp;
    _srtp = a?.srtp ?? SrtpMode.disabled;
    _ice = a?.ice ?? false;
    _publishPresence = a?.publishPresence ?? false;
    _allowRewrite = a?.allowRewrite ?? true;
    _disableSessionTimer = a?.disableSessionTimer ?? false;
    _isActive = a?.isActive ?? true;
  }

  @override
  void dispose() {
    _labelCtrl.dispose();
    _serverCtrl.dispose();
    _domainCtrl.dispose();
    _proxyCtrl.dispose();
    _usernameCtrl.dispose();
    _authIdCtrl.dispose();
    _passwordCtrl.dispose();
    _displayNameCtrl.dispose();
    _prefixCtrl.dispose();
    _dialPlanCtrl.dispose();
    _voicemailCtrl.dispose();
    _regRefreshCtrl.dispose();
    _keepAliveCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final server = _serverCtrl.text.trim();
    final domain =
        _domainCtrl.text.trim().isNotEmpty ? _domainCtrl.text.trim() : server;
    final account = SipAccount(
      id: widget.existing?.id ?? 'acc-${DateTime.now().microsecondsSinceEpoch}',
      label: _labelCtrl.text.trim(),
      server: server,
      proxy: _proxyCtrl.text.trim(),
      domain: domain,
      username: _usernameCtrl.text.trim(),
      authId: _authIdCtrl.text.trim(),
      password: _passwordCtrl.text,
      displayName: _displayNameCtrl.text.trim(),
      transport: _transport,
      srtp: _srtp,
      ice: _ice,
      publishPresence: _publishPresence,
      allowRewrite: _allowRewrite,
      disableSessionTimer: _disableSessionTimer,
      dialingPrefix: _prefixCtrl.text.trim(),
      dialPlan: _dialPlanCtrl.text.trim(),
      voicemailNumber: _voicemailCtrl.text.trim(),
      registerRefreshSec: int.tryParse(_regRefreshCtrl.text.trim()) ?? 300,
      keepAliveSec: int.tryParse(_keepAliveCtrl.text.trim()) ?? 15,
      isActive: _isActive,
    );
    await widget.controller.saveAccount(account);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNarrowDialog = MediaQuery.sizeOf(context).width < 400;
    return AlertDialog(
      insetPadding: isNarrowDialog
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      title: Text(
        widget.existing == null ? l10n.accountsAdd : l10n.accountsEdit,
      ),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _labelCtrl,
                  decoration: InputDecoration(labelText: l10n.accountsLabel),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _serverCtrl,
                  decoration: InputDecoration(labelText: l10n.accountsServer),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.settingsValidationRequired
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _domainCtrl,
                  decoration: InputDecoration(labelText: l10n.accountsDomain),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _usernameCtrl,
                  decoration: InputDecoration(labelText: l10n.accountsUsername),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.settingsValidationRequired
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: l10n.accountsPassword,
                    suffixIcon: IconButton(
                      onPressed: () =>
                          setState(() => _obscurePassword = !_obscurePassword),
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _displayNameCtrl,
                  decoration:
                      InputDecoration(labelText: l10n.accountsDisplayName),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.accountsActive),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
                const SizedBox(height: 4),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(top: 8, bottom: 8),
                  title: Text(
                    l10n.accountsAdvancedSection,
                    style: context.textTheme.titleSmall,
                  ),
                  children: [
                    TextFormField(
                      controller: _proxyCtrl,
                      decoration: InputDecoration(labelText: l10n.accountsProxy),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _authIdCtrl,
                      decoration:
                          InputDecoration(labelText: l10n.accountsAuthId),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SipTransport>(
                      isExpanded: true,
                      initialValue: _transport,
                      decoration:
                          InputDecoration(labelText: l10n.accountsTransport),
                      items: SipTransport.values
                          .map(
                            (t) => DropdownMenuItem(
                              value: t,
                              child: Text(t.name.toUpperCase()),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setState(() => _transport = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SrtpMode>(
                      isExpanded: true,
                      initialValue: _srtp,
                      decoration: InputDecoration(labelText: l10n.accountsSrtp),
                      items: [
                        DropdownMenuItem(
                          value: SrtpMode.disabled,
                          child: Text(l10n.accountsSrtpDisabled),
                        ),
                        DropdownMenuItem(
                          value: SrtpMode.optional,
                          child: Text(l10n.accountsSrtpOptional),
                        ),
                        DropdownMenuItem(
                          value: SrtpMode.mandatory,
                          child: Text(l10n.accountsSrtpMandatory),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _srtp = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _prefixCtrl,
                      decoration: InputDecoration(
                        labelText: l10n.accountsDialingPrefix,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _dialPlanCtrl,
                      decoration:
                          InputDecoration(labelText: l10n.accountsDialPlan),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _voicemailCtrl,
                      decoration:
                          InputDecoration(labelText: l10n.accountsVoicemail),
                    ),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, c) {
                        final regField = TextFormField(
                          controller: _regRefreshCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l10n.accountsRegisterRefresh,
                          ),
                        );
                        final kaField = TextFormField(
                          controller: _keepAliveCtrl,
                          keyboardType: TextInputType.number,
                          decoration: InputDecoration(
                            labelText: l10n.accountsKeepAlive,
                          ),
                        );
                        if (c.maxWidth < 360) {
                          return Column(
                            children: [
                              regField,
                              const SizedBox(height: 12),
                              kaField,
                            ],
                          );
                        }
                        return Row(
                          children: [
                            Expanded(child: regField),
                            const SizedBox(width: 12),
                            Expanded(child: kaField),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.accountsIce),
                      value: _ice,
                      onChanged: (v) => setState(() => _ice = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.accountsPublish),
                      value: _publishPresence,
                      onChanged: (v) => setState(() => _publishPresence = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.accountsAllowRewrite),
                      value: _allowRewrite,
                      onChanged: (v) => setState(() => _allowRewrite = v),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.accountsDisableSessionTimer),
                      value: _disableSessionTimer,
                      onChanged: (v) =>
                          setState(() => _disableSessionTimer = v),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
