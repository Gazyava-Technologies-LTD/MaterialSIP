import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';
import '../common/expressive_widgets.dart';

/// Contacts directory with instant search, favorites, CRUD dialogs, and
/// adaptive List-Detail layout on expanded desktop windows.
class ContactsView extends StatefulWidget {
  const ContactsView({
    super.key,
    required this.controller,
    required this.isExpanded,
  });

  final AppController controller;
  final bool isExpanded;

  @override
  State<ContactsView> createState() => _ContactsViewState();
}

class _ContactsViewState extends State<ContactsView> {
  final _searchCtrl = TextEditingController();
  String? _selectedId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<Contact> _filteredContacts() {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) {
      return widget.controller.contacts;
    }
    return widget.controller.contacts
        .where(
          (c) =>
              c.name.toLowerCase().contains(q) ||
              c.number.toLowerCase().contains(q) ||
              c.notes.toLowerCase().contains(q),
        )
        .toList();
  }

  Future<void> _openEditor(BuildContext context, {Contact? existing}) async {
    final contact = await showDialog<Contact>(
      context: context,
      builder: (_) => _ContactEditorDialog(existing: existing),
    );
    if (contact != null) {
      await widget.controller.saveContact(contact);
      if (mounted) {
        setState(() => _selectedId = contact.id);
      }
    }
  }

  Future<void> _confirmDelete(BuildContext context, Contact contact) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.contactsDeleteConfirmTitle),
        content: Text(l10n.contactsDeleteConfirmBody(contact.name)),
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
    if (ok == true) {
      await widget.controller.deleteContact(contact.id);
      setState(() => _selectedId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final contacts = _filteredContacts();
    final selected = contacts.where((c) => c.id == _selectedId).firstOrNull ??
        (contacts.isNotEmpty ? contacts.first : null);

    final listPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: LayoutBuilder(
            builder: (context, c) {
              final narrow = c.maxWidth < 380;
              return Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: l10n.contactsSearchHint,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                tooltip: l10n.actionClear,
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close_rounded),
                              )
                            : null,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (narrow)
                    IconButton.filledTonal(
                      tooltip: l10n.contactsAdd,
                      onPressed: () => _openEditor(context),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                    )
                  else
                    FilledButton.tonalIcon(
                      onPressed: () => _openEditor(context),
                      icon: const Icon(Icons.person_add_alt_1_rounded),
                      label: Text(
                        l10n.actionAdd,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
              );
            },
          ),
        ),
        Expanded(
          child: contacts.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.contacts_outlined,
                          size: 44,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.contactsEmptyTitle,
                          style: context.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.contactsEmptySubtitle,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: () => _openEditor(context),
                          icon: const Icon(Icons.person_add_alt_1_rounded),
                          label: Text(l10n.contactsAdd),
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  itemCount: contacts.length,
                  separatorBuilder: (_, _) =>
                      const Divider(indent: 68, endIndent: 12),
                  itemBuilder: (context, index) {
                    final contact = contacts[index];
                    final isSelected =
                        widget.isExpanded && selected?.id == contact.id;
                    return ListTile(
                      selected: isSelected,
                      selectedTileColor: scheme.secondaryContainer,
                      leading: CircleAvatar(
                        backgroundColor: contact.isFavorite
                            ? scheme.tertiaryContainer
                            : scheme.primaryContainer,
                        foregroundColor: contact.isFavorite
                            ? scheme.onTertiaryContainer
                            : scheme.onPrimaryContainer,
                        child: Text(avatarInitials(contact.name)),
                      ),
                      title: Row(
                        children: [
                          Expanded(
                            child: Text(
                              contact.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textTheme.titleMedium,
                            ),
                          ),
                          if (contact.isFavorite)
                            Icon(
                              Icons.star_rounded,
                              size: 16,
                              color: scheme.tertiary,
                            ),
                        ],
                      ),
                      subtitle: Text(
                        contact.number,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: MaterialSipTheme.tabularFigures,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.actionCall,
                            onPressed: () => widget.controller.dial(
                              contact.number,
                              displayName: contact.name,
                            ),
                            icon: Icon(
                              Icons.call_rounded,
                              color: context.sipTokens.callAccept,
                            ),
                          ),
                          if (!widget.isExpanded)
                            PopupMenuButton<String>(
                              onSelected: (action) {
                                if (action == 'edit') {
                                  _openEditor(context, existing: contact);
                                } else if (action == 'delete') {
                                  _confirmDelete(context, contact);
                                }
                              },
                              itemBuilder: (_) => [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text(l10n.actionEdit),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text(l10n.actionDelete),
                                ),
                              ],
                            ),
                        ],
                      ),
                      onTap: () {
                        setState(() => _selectedId = contact.id);
                        if (!widget.isExpanded) {
                          _openEditor(context, existing: contact);
                        }
                      },
                    );
                  },
                ),
        ),
      ],
    );

    if (!widget.isExpanded) {
      return listPane;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(flex: 5, child: listPane),
        const VerticalDivider(width: 1),
        Expanded(
          flex: 4,
          child: selected == null
              ? Center(
                  child: Text(
                    l10n.contactsEmptyTitle,
                    style: context.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: ShapeDecoration(
                              color: scheme.primaryContainer,
                              shape: RoundedSuperellipseBorder(
                                borderRadius: BorderRadius.circular(
                                  context.sipTokens.radiusMd,
                                ),
                              ),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              avatarInitials(selected.name),
                              style: context.textTheme.headlineSmall?.copyWith(
                                color: scheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  selected.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.headlineSmall,
                                ),
                                Text(
                                  selected.number,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textTheme.bodyLarge?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                    fontFeatures:
                                        MaterialSipTheme.tabularFigures,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: l10n.contactsFavorite,
                            onPressed: () => widget.controller.saveContact(
                              selected.copyWith(
                                isFavorite: !selected.isFavorite,
                              ),
                            ),
                            icon: Icon(
                              selected.isFavorite
                                  ? Icons.star_rounded
                                  : Icons.star_border_rounded,
                              color: selected.isFavorite
                                  ? scheme.tertiary
                                  : scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      if (selected.notes.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.contactsNotesLabel,
                                  style: context.textTheme.labelMedium?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(selected.notes),
                              ],
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: context.sipTokens.callAccept,
                              foregroundColor: context.sipTokens.onCallAccept,
                            ),
                            onPressed: () => widget.controller.dial(
                              selected.number,
                              displayName: selected.name,
                            ),
                            icon: const Icon(Icons.call_rounded),
                            label: Text(l10n.actionCall),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: () =>
                                _openEditor(context, existing: selected),
                            icon: const Icon(Icons.edit_outlined),
                            label: Text(l10n.actionEdit),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _confirmDelete(context, selected),
                            icon: const Icon(Icons.delete_outline_rounded),
                            label: Text(l10n.actionDelete),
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

class _ContactEditorDialog extends StatefulWidget {
  const _ContactEditorDialog({this.existing});

  final Contact? existing;

  @override
  State<_ContactEditorDialog> createState() => _ContactEditorDialogState();
}

class _ContactEditorDialogState extends State<_ContactEditorDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _numberCtrl;
  late final TextEditingController _notesCtrl;
  late bool _isFav;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _numberCtrl = TextEditingController(text: widget.existing?.number ?? '');
    _notesCtrl = TextEditingController(text: widget.existing?.notes ?? '');
    _isFav = widget.existing?.isFavorite ?? false;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _numberCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isNarrowDialog = MediaQuery.sizeOf(context).width < 400;
    return AlertDialog(
      insetPadding: isNarrowDialog
          ? const EdgeInsets.symmetric(horizontal: 16, vertical: 24)
          : const EdgeInsets.symmetric(horizontal: 40, vertical: 24),
      title: Text(widget.existing == null ? l10n.contactsAdd : l10n.contactsEdit),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _nameCtrl,
                  autofocus: true,
                  decoration: InputDecoration(labelText: l10n.contactsNameLabel),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.settingsValidationRequired
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _numberCtrl,
                  decoration: InputDecoration(labelText: l10n.contactsNumberLabel),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.settingsValidationRequired
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _notesCtrl,
                  maxLines: 2,
                  decoration: InputDecoration(labelText: l10n.contactsNotesLabel),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.contactsFavorite),
                  value: _isFav,
                  onChanged: (v) => setState(() => _isFav = v),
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
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.of(context).pop(
                Contact(
                  id: widget.existing?.id ??
                      'c-${DateTime.now().microsecondsSinceEpoch}',
                  name: _nameCtrl.text.trim(),
                  number: _numberCtrl.text.trim(),
                  notes: _notesCtrl.text.trim(),
                  isFavorite: _isFav,
                ),
              );
            }
          },
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
