import 'package:flutter/material.dart';
import '../audit_service.dart';
import '../care_errors.dart';
import 'call_light/care_theme.dart';
import 'call_light/care_widgets.dart';
import 'call_light/theme_palette.dart';
import 'admin_kit.dart';
import 'admin_theme.dart';

class SystemAuditScreen extends StatefulWidget {
  const SystemAuditScreen({super.key});

  @override
  State<SystemAuditScreen> createState() => _SystemAuditScreenState();
}

class _SystemAuditScreenState extends State<SystemAuditScreen> {
  final AuditService _auditService = AuditService();
  late final Stream<List<AuditEntry>> _audit = _auditService.auditStream();

  final _auditSearchController = TextEditingController();

  String _auditQuery = '';

  AppPalette get _palette => AdminPaletteScope.of(context);

  @override
  void dispose() {
    _auditSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<AuditEntry>>(
      stream: _audit,
      builder: (context, audit) => SystemAuditView(
        palette: _palette,
        searchController: _auditSearchController,
        query: _auditQuery,
        onQueryChanged: (value) => setState(() => _auditQuery = value.trim().toLowerCase()),
        onClearQuery: () {
          _auditSearchController.clear();
          setState(() => _auditQuery = '');
        },
        entries: audit.data,
        auditError: audit.hasError
            ? careErrorMessage(audit.error!, fallback: 'Couldn’t load the audit log. Check the connection and try again.')
            : null,
      ),
    );
  }
}

/// The record of what's been done. Alert ranges are no longer set here:
/// each caregiver sets their own on Profile.
class SystemAuditView extends StatelessWidget {
  final AppPalette palette;
  final TextEditingController searchController;
  final String query;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClearQuery;

  /// Null until the first snapshot arrives.
  final List<AuditEntry>? entries;
  final String? auditError;

  const SystemAuditView({
    super.key,
    required this.palette,
    required this.searchController,
    required this.query,
    required this.onQueryChanged,
    required this.onClearQuery,
    required this.entries,
    this.auditError,
  });

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return AdminPage(
      children: [
        SectionHeader('Audit trail', palette: p),
        // UC 7.0 Alternative Flow: search/filter input to narrow logs by
        // specific user action keywords (e.g. "unpair", "fall", "grant").
        TextField(
          controller: searchController,
          onChanged: onQueryChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Search the log',
            hintText: 'For example: unlink, fall',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: query.isEmpty
                ? null
                : IconButton(tooltip: 'Clear search', icon: const Icon(Icons.close_rounded), onPressed: onClearQuery),
          ),
        ),
        const SizedBox(height: Care.stackGap),
        _auditBody(context),
      ],
    );
  }

  Widget _auditBody(BuildContext context) {
    final p = palette;
    if (auditError != null) return AdminErrorNotice(palette: p, message: auditError!);
    final logs = entries;
    if (logs == null) return LoadingNotice(palette: p, label: 'Loading the audit log');
    if (logs.isEmpty) {
      return EmptyNotice(
        palette: p,
        title: 'Nothing logged yet',
        message: 'Sign-ins, alerts and admin changes are recorded here.',
      );
    }
    final shown = query.isEmpty
        ? logs
        : [
            for (final log in logs)
              if (log.type.toLowerCase().contains(query) || log.message.toLowerCase().contains(query)) log,
          ];
    if (shown.isEmpty) {
      return EmptyNotice(palette: p, title: 'No matches', message: 'Nothing in the log matches “$query”.');
    }
    return PlateRows(palette: p, children: [for (final log in shown) _AuditRow(palette: p, entry: log)]);
  }
}

class _AuditRow extends StatelessWidget {
  final AppPalette palette;
  final AuditEntry entry;

  const _AuditRow({required this.palette, required this.entry});

  /// The stored type codes, as words.
  static String typeLabel(String type) => switch (type.toUpperCase()) {
    'AUTH' => 'Sign-in',
    'ALERT' => 'Alert',
    'SYNC' => 'Sync',
    'SYSTEM' => 'System',
    'ADMIN' => 'Admin',
    '' => 'Event',
    _ => '${type[0].toUpperCase()}${type.substring(1).toLowerCase()}',
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.message, style: text.bodyLarge),
            const SizedBox(height: 4),
            Text(
              '${typeLabel(entry.type)} · ${careEventTime(entry.timestamp)}',
              style: text.bodySmall!.copyWith(
                // Alerts are the entries staff scan the log for.
                color: entry.type.toUpperCase() == 'ALERT' ? palette.warnInk : null,
                fontWeight: entry.type.toUpperCase() == 'ALERT' ? FontWeight.w700 : null,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
