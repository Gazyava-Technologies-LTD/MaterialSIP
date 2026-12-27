import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/app_controller.dart';
import '../../core/models/sip_models.dart';
import '../../l10n/app_localizations.dart';
import '../common/expressive_widgets.dart';

enum _RecentsFilter { all, missed, incoming, outgoing }

/// Call History view with search, M3 FilterChips, and adaptive List-Detail pane.
class RecentsView extends StatefulWidget {
  const RecentsView({
    super.key,
    required this.controller,
    required this.isExpanded,
  });

  final AppController controller;
  final bool isExpanded;

  @override
  State<RecentsView> createState() => _RecentsViewState();
}

class _RecentsViewState extends State<RecentsView> {
  final _searchCtrl = TextEditingController();
  _RecentsFilter _filter = _RecentsFilter.all;
  String? _selectedId;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<CallLogEntry> _filteredLogs() {
    final query = _searchCtrl.text.trim().toLowerCase();
    return widget.controller.callLogs.where((entry) {
      final matchesFilter = switch (_filter) {
        _RecentsFilter.all => true,
        _RecentsFilter.missed => entry.direction == CallDirection.missed,
        _RecentsFilter.incoming => entry.direction == CallDirection.incoming,
        _RecentsFilter.outgoing => entry.direction == CallDirection.outgoing,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return entry.name.toLowerCase().contains(query) ||
          entry.number.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.recentsClearConfirmTitle),
        content: Text(l10n.recentsClearConfirmBody),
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
      await widget.controller.clearCallLogs();
      setState(() => _selectedId = null);
    }
  }

  Future<void> _saveToContacts(BuildContext context, CallLogEntry entry) async {
    final l10n = AppLocalizations.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _SaveContactNameDialog(
        initialName: entry.name.isNotEmpty ? entry.name : entry.number,
      ),
    );
    if (name != null && name.isNotEmpty) {
      await widget.controller.saveContact(
        Contact(
          id: 'c-${DateTime.now().microsecondsSinceEpoch}',
          name: name,
          number: entry.number,
        ),
      );
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.snackbarSaved)));
      }
    }
  }

  void _showDetailSheet(BuildContext context, CallLogEntry entry) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.colorScheme.surfaceContainerLow,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(context.sipTokens.radiusXl),
        ),
      ),
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _CallDetailPane(
          entry: entry,
          onCall: () {
            Navigator.of(ctx).pop();
            widget.controller.dial(entry.number, displayName: entry.name);
          },
          onAddToContacts: () {
            Navigator.of(ctx).pop();
            _saveToContacts(context, entry);
          },
          onDelete: () {
            Navigator.of(ctx).pop();
            widget.controller.deleteCallLog(entry.id);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final logs = _filteredLogs();
    final selected = logs.where((e) => e.id == _selectedId).firstOrNull ??
        (logs.isNotEmpty ? logs.first : null);

    final listPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: InputDecoration(
                    hintText: l10n.recentsSearchHint,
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
              if (widget.controller.callLogs.isNotEmpty) ...[
                const SizedBox(width: 8),
                IconButton(
                  tooltip: l10n.recentsClearAll,
                  onPressed: () => _confirmClearAll(context),
                  icon: const Icon(Icons.delete_sweep_outlined),
                ),
              ],
            ],
          ),
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final f in _RecentsFilter.values) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    selected: _filter == f,
                    label: Text(switch (f) {
                      _RecentsFilter.all => l10n.recentsFilterAll,
                      _RecentsFilter.missed => l10n.recentsFilterMissed,
                      _RecentsFilter.incoming => l10n.recentsFilterIncoming,
                      _RecentsFilter.outgoing => l10n.recentsFilterOutgoing,
                    }),
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: logs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history_rounded,
                          size: 44,
                          color: scheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.recentsEmptyTitle,
                          style: context.textTheme.titleMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          l10n.recentsEmptySubtitle,
                          style: context.textTheme.bodyMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  itemCount: logs.length,
                  separatorBuilder: (_, _) =>
                      const Divider(indent: 68, endIndent: 12),
                  itemBuilder: (context, index) {
                    final entry = logs[index];
                    final isSelected =
                        widget.isExpanded && selected?.id == entry.id;
                    final (IconData dirIcon, Color dirColor) =
                        switch (entry.direction) {
                      CallDirection.incoming => (
                          Icons.call_received_rounded,
                          context.sipTokens.statusOnline,
                        ),
                      CallDirection.outgoing => (
                          Icons.call_made_rounded,
                          scheme.primary,
                        ),
                      CallDirection.missed => (
                          Icons.call_missed_rounded,
                          scheme.error,
                        ),
                    };

                    return ListTile(
                      selected: isSelected,
                      selectedTileColor: scheme.secondaryContainer,
                      leading: CircleAvatar(
                        backgroundColor: entry.direction == CallDirection.missed
                            ? scheme.errorContainer
                            : scheme.surfaceContainerHighest,
                        foregroundColor: dirColor,
                        child: Icon(dirIcon, size: 20),
                      ),
                      title: Text(
                        entry.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.titleMedium?.copyWith(
                          color: entry.direction == CallDirection.missed
                              ? scheme.error
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        '${DateFormat.Hm().format(entry.timestamp)} · ${entry.durationSeconds > 0 ? formatDurationSeconds(entry.durationSeconds) : entry.number}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontFeatures: MaterialSipTheme.tabularFigures,
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: l10n.actionCall,
                        onPressed: () => widget.controller.dial(
                          entry.number,
                          displayName: entry.name,
                        ),
                        icon: Icon(
                          Icons.call_rounded,
                          color: context.sipTokens.callAccept,
                        ),
                      ),
                      onTap: () {
                        setState(() => _selectedId = entry.id);
                        if (!widget.isExpanded) {
                          _showDetailSheet(context, entry);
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
                    l10n.recentsEmptyTitle,
                    style: context.textTheme.bodyLarge?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: _CallDetailPane(
                    entry: selected,
                    onCall: () => widget.controller.dial(
                      selected.number,
                      displayName: selected.name,
                    ),
                    onAddToContacts: () => _saveToContacts(context, selected),
                    onDelete: () {
                      widget.controller.deleteCallLog(selected.id);
                      setState(() => _selectedId = null);
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _CallDetailPane extends StatelessWidget {
  const _CallDetailPane({
    required this.entry,
    required this.onCall,
    required this.onAddToContacts,
    required this.onDelete,
  });

  final CallLogEntry entry;
  final VoidCallback onCall;
  final VoidCallback onAddToContacts;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = context.colorScheme;
    final dirLabel = switch (entry.direction) {
      CallDirection.incoming => l10n.recentsDirectionIncoming,
      CallDirection.outgoing => l10n.recentsDirectionOutgoing,
      CallDirection.missed => l10n.recentsDirectionMissed,
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: scheme.primaryContainer,
              foregroundColor: scheme.onPrimaryContainer,
              child: Text(
                avatarInitials(entry.displayTitle),
                style: context.textTheme.titleMedium,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.displayTitle,
                    style: context.textTheme.headlineSmall,
                  ),
                  Text(
                    entry.number,
                    style: context.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontFeatures: MaterialSipTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _MetaRow(label: l10n.recentsDetailTitle, value: dirLabel),
                const Divider(height: 18),
                _MetaRow(
                  label: l10n.recentsTimestamp,
                  value: DateFormat('yyyy-MM-dd HH:mm:ss')
                      .format(entry.timestamp),
                ),
                const Divider(height: 18),
                _MetaRow(
                  label: l10n.recentsDuration,
                  value: formatDurationSeconds(entry.durationSeconds),
                ),
                if (entry.sipInfo.isNotEmpty) ...[
                  const Divider(height: 18),
                  _MetaRow(label: l10n.recentsSipInfo, value: entry.sipInfo),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: context.sipTokens.callAccept,
                foregroundColor: context.sipTokens.onCallAccept,
              ),
              onPressed: onCall,
              icon: const Icon(Icons.call_rounded),
              label: Text(l10n.actionCall),
            ),
            FilledButton.tonalIcon(
              onPressed: onAddToContacts,
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: Text(l10n.recentsAddToContacts),
            ),
            OutlinedButton.icon(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(l10n.actionDelete),
            ),
          ],
        ),
      ],
    );
  }
}

class _MetaRow extends StatelessWidget {
  const _MetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Flexible(
          child: Text(
            label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.bodyMedium?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: context.textTheme.titleSmall?.copyWith(
              fontFeatures: MaterialSipTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}

class _SaveContactNameDialog extends StatefulWidget {
  const _SaveContactNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_SaveContactNameDialog> createState() => _SaveContactNameDialogState();
}

class _SaveContactNameDialogState extends State<_SaveContactNameDialog> {
  late final TextEditingController _nameCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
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
      title: Text(l10n.recentsAddToContacts),
      content: TextField(
        controller: _nameCtrl,
        autofocus: true,
        decoration: InputDecoration(labelText: l10n.contactsNameLabel),
        onSubmitted: (v) => Navigator.of(context).pop(v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.actionCancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_nameCtrl.text.trim()),
          child: Text(l10n.actionSave),
        ),
      ],
    );
  }
}
