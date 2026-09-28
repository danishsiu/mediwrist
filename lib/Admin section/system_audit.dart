import 'package:flutter/material.dart';
import '../admin_service.dart';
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
  final AdminService _adminService = AdminService();
  late final Stream<AlertThresholds> _thresholds = _adminService.alertThresholdsStream();
  late final Stream<List<AuditEntry>> _audit = _auditService.auditStream();

  final _minHrController = TextEditingController();
  final _maxHrController = TextEditingController();
  final _minSpo2Controller = TextEditingController();
  final _auditSearchController = TextEditingController();

  bool _loadedThresholds = false;
  bool _savingThresholds = false;
  String _auditQuery = '';

  AppPalette get _palette => AdminPaletteScope.of(context);

  // UC 6.0 Alternative Flow: reject illogical ranges (e.g. min threshold
  // higher than max) with a validation error instead of committing them.
  String? _validateThresholds(int minHr, int maxHr, int minSpo2) {
    if (minHr >= maxHr) {
      return 'Min heart rate must be lower than max heart rate.';
    }
    if (minHr < 0 || maxHr > 300) {
      return 'Heart rate must be between 0 and 300 bpm.';
    }
    if (minSpo2 < 0 || minSpo2 > 100) {
      return 'Min SpO2 must be between 0 and 100%.';
    }
    return null;
  }

  Future<void> _saveThresholds() async {
    final minHr = int.tryParse(_minHrController.text.trim());
    final maxHr = int.tryParse(_maxHrController.text.trim());
    final minSpo2 = int.tryParse(_minSpo2Controller.text.trim());

    if (minHr == null || maxHr == null || minSpo2 == null) {
      showCareSnack(context, _palette, 'Enter a whole number in every field.', tone: SnackTone.error);
      return;
    }

    final validationError = _validateThresholds(minHr, maxHr, minSpo2);
    if (validationError != null) {
      showCareSnack(context, _palette, validationError, tone: SnackTone.error);
      return;
    }

    setState(() => _savingThresholds = true);
    try {
      await _adminService.saveAlertThresholds(
        AlertThresholds(minHeartRate: minHr, maxHeartRate: maxHr, minSpo2: minSpo2),
      );
      if (mounted) showCareSnack(context, _palette, 'Alert thresholds saved for every patient');
    } catch (e) {
      if (mounted) {
        showCareSnack(
          context,
          _palette,
          careErrorMessage(e, fallback: 'Couldn’t save the thresholds. Try again.'),
          tone: SnackTone.error,
        );
      }
    } finally {
      if (mounted) setState(() => _savingThresholds = false);
    }
  }

  @override
  void dispose() {
    _minHrController.dispose();
    _maxHrController.dispose();
    _minSpo2Controller.dispose();
    _auditSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AlertThresholds>(
      stream: _thresholds,
      builder: (context, thresholds) {
        if (!_loadedThresholds && thresholds.hasData) {
          final t = thresholds.data!;
          _minHrController.text = t.minHeartRate.toString();
          _maxHrController.text = t.maxHeartRate.toString();
          _minSpo2Controller.text = t.minSpo2.toString();
          _loadedThresholds = true;
        }
        return StreamBuilder<List<AuditEntry>>(
          stream: _audit,
          builder: (context, audit) => SystemAuditView(
            palette: _palette,
            // A failed read still leaves the fields open, so an admin can
            // set values rather than face a form that never unlocks.
            thresholdsLoaded: _loadedThresholds || thresholds.hasError,
            minHrController: _minHrController,
            maxHrController: _maxHrController,
            minSpo2Controller: _minSpo2Controller,
            saving: _savingThresholds,
            onSave: _saveThresholds,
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
      },
    );
  }
}

/// The settings that apply to everyone, then the record of what's been
/// done.
class SystemAuditView extends StatelessWidget {
  final AppPalette palette;
  final bool thresholdsLoaded;
  final TextEditingController minHrController;
  final TextEditingController maxHrController;
  final TextEditingController minSpo2Controller;
  final bool saving;
  final VoidCallback onSave;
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
    required this.thresholdsLoaded,
    required this.minHrController,
    required this.maxHrController,
    required this.minSpo2Controller,
    required this.saving,
    required this.onSave,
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
        SectionHeader('Alert thresholds', palette: p),
        _Thresholds(
          palette: p,
          loaded: thresholdsLoaded,
          minHr: minHrController,
          maxHr: maxHrController,
          minSpo2: minSpo2Controller,
          saving: saving,
          onSave: onSave,
        ),
        const SizedBox(height: Care.sectionGap),
        SectionHeader('Audit trail', palette: p),
        // UC 7.0 Alternative Flow: search/filter input to narrow logs by
        // specific user action keywords (e.g. "unpair", "threshold", "grant").
        TextField(
          controller: searchController,
          onChanged: onQueryChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            labelText: 'Search the log',
            hintText: 'For example: unlink, threshold',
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

class _Thresholds extends StatelessWidget {
  final AppPalette palette;
  final bool loaded;
  final TextEditingController minHr;
  final TextEditingController maxHr;
  final TextEditingController minSpo2;
  final bool saving;
  final VoidCallback onSave;

  const _Thresholds({
    required this.palette,
    required this.loaded,
    required this.minHr,
    required this.maxHr,
    required this.minSpo2,
    required this.saving,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    Widget field(String label, String suffix, TextEditingController c) => TextField(
      controller: c,
      enabled: loaded,
      keyboardType: TextInputType.number,
      style: Care.figure(palette, size: 18, weight: FontWeight.w500),
      decoration: InputDecoration(labelText: label, suffixText: suffix),
    );
    final fields = [
      field('Min heart rate', 'bpm', minHr),
      field('Max heart rate', 'bpm', maxHr),
      field('Min SpO2', '%', minSpo2),
    ];

    return Plate(
      palette: palette,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'These apply to every patient. A reading outside them is flagged as out of range.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          LayoutBuilder(
            builder: (context, box) {
              if (box.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 520) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < fields.length; i++) ...[
                      if (i > 0) const SizedBox(width: 12),
                      Expanded(child: fields[i]),
                    ],
                  ],
                );
              }
              return Column(
                children: [
                  for (var i = 0; i < fields.length; i++) ...[
                    if (i > 0) const SizedBox(height: 12),
                    fields[i],
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: (saving || !loaded) ? null : onSave,
              child: Text(saving ? 'Saving…' : 'Save thresholds'),
            ),
          ),
        ],
      ),
    );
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
