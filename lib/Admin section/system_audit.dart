import 'package:flutter/material.dart';
import '../admin_service.dart';
import '../audit_service.dart';
import '../app_theme.dart';

class system_audit extends StatefulWidget {
  const system_audit({super.key});

  @override
  State<system_audit> createState() => _SystemAuditState();
}

class _SystemAuditState extends State<system_audit> {
  final AuditService _auditService = AuditService();
  final AdminService _adminService = AdminService();

  final _minHrController = TextEditingController();
  final _maxHrController = TextEditingController();
  final _minSpo2Controller = TextEditingController();
  final _auditSearchController = TextEditingController();

  bool _loadedThresholds = false;
  bool _savingThresholds = false;
  String _auditQuery = '';

  String _formatTime(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms);
    // The log spans days, so a bare time of day can't tell today's rows
    // from last week's.
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return "${d.day} ${months[d.month - 1]} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}";
  }

  // UC 6.0 Alternative Flow: reject illogical ranges (e.g. min threshold
  // higher than max) with a validation error instead of committing them.
  String? _validateThresholds(int minHr, int maxHr, int minSpo2) {
    if (minHr >= maxHr) {
      return 'Min Heart Rate must be lower than Max Heart Rate.';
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
    final minHr = int.tryParse(_minHrController.text);
    final maxHr = int.tryParse(_maxHrController.text);
    final minSpo2 = int.tryParse(_minSpo2Controller.text);

    if (minHr == null || maxHr == null || minSpo2 == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a whole number in every field.'), backgroundColor: AppColors.danger),
      );
      return;
    }

    final validationError = _validateThresholds(minHr, maxHr, minSpo2);
    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationError), backgroundColor: AppColors.danger),
      );
      return;
    }

    setState(() => _savingThresholds = true);
    try {
      final thresholds = AlertThresholds(
        minHeartRate: minHr,
        maxHeartRate: maxHr,
        minSpo2: minSpo2,
      );
      await _adminService.saveAlertThresholds(thresholds);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Global alert thresholds updated'), backgroundColor: AppColors.violet),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e'), backgroundColor: AppColors.danger),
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
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('System & Audit', style: AppText.theme.headlineLarge?.copyWith(color: AppColors.adminTextPrimary)),
          const SizedBox(height: 4),
          Text('Set alert thresholds and review recent activity.', style: AppText.theme.bodyMedium?.copyWith(color: AppColors.adminTextSecondary)),
          const SizedBox(height: 24),

          // --- Global Alert Thresholds ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.adminSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: StreamBuilder<AlertThresholds>(
              stream: _adminService.alertThresholdsStream(),
              builder: (context, snapshot) {
                final thresholds = snapshot.data ?? AlertThresholds();
                if (!_loadedThresholds && snapshot.hasData) {
                  _minHrController.text = thresholds.minHeartRate.toString();
                  _maxHrController.text = thresholds.maxHeartRate.toString();
                  _minSpo2Controller.text = thresholds.minSpo2.toString();
                  _loadedThresholds = true;
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.tune_rounded, color: AppColors.violet, size: 22),
                        const SizedBox(width: 10),
                        Text('Global Alert Thresholds', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.adminTextPrimary)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Applies to every patient. Readings outside these limits are flagged as out of range.',
                      style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(child: _thresholdField('Min Heart Rate', _minHrController)),
                        const SizedBox(width: 12),
                        Expanded(child: _thresholdField('Max Heart Rate', _maxHrController)),
                        const SizedBox(width: 12),
                        Expanded(child: _thresholdField('Min SpO2 %', _minSpo2Controller)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 42,
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.violet.withValues(alpha: 0.15),
                          foregroundColor: AppColors.violet,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _savingThresholds ? null : _saveThresholds,
                        icon: _savingThresholds
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.violet))
                            : const Icon(Icons.save_outlined, size: 16),
                        label: const Text('Save Thresholds', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: 24),

          // --- Audit Log ---
          Text('Audit Trail', style: AppText.theme.titleLarge?.copyWith(fontSize: 16, color: AppColors.adminTextPrimary)),
          const SizedBox(height: 12),

          // UC 7.0 Alternative Flow: search/filter input to narrow logs by
          // specific user action keywords (e.g. "unpair", "threshold", "grant").
          TextField(
            controller: _auditSearchController,
            style: const TextStyle(color: AppColors.adminTextPrimary, fontSize: 13),
            onChanged: (value) => setState(() => _auditQuery = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search (e.g. unlink, threshold)',
              hintStyle: TextStyle(color: AppColors.adminTextMuted, fontSize: 13),
              prefixIcon: Icon(Icons.search, color: AppColors.adminTextMuted, size: 18),
              suffixIcon: _auditQuery.isEmpty
                  ? null
                  : IconButton(
                icon: Icon(Icons.clear, color: AppColors.adminTextMuted, size: 18),
                onPressed: () {
                  _auditSearchController.clear();
                  setState(() => _auditQuery = '');
                },
              ),
              filled: true,
              fillColor: AppColors.adminSurfaceAlt,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.adminSurface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.adminBorder),
            ),
            child: StreamBuilder<List<AuditEntry>>(
              stream: _auditService.auditStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator(color: AppColors.violet)),
                  );
                }

                if (snapshot.hasError) {
                  return Text('Failed to load audit log: ${snapshot.error}', style: const TextStyle(color: AppColors.danger));
                }

                final logs = snapshot.data ?? [];
                final filteredLogs = _auditQuery.isEmpty
                    ? logs
                    : logs.where((log) {
                  return log.type.toLowerCase().contains(_auditQuery) ||
                      log.message.toLowerCase().contains(_auditQuery);
                }).toList();

                if (logs.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text('No audit events logged yet.', style: TextStyle(color: AppColors.adminTextSecondary)),
                  );
                }

                if (filteredLogs.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Text('No audit events match your search.', style: TextStyle(color: AppColors.adminTextSecondary)),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    Color typeColor = log.type == 'ALERT'
                        ? AppColors.warning
                        : log.type == 'SYNC'
                        ? AppColors.violet
                        : log.type == 'SYSTEM'
                        ? const Color(0xFF9333EA)
                        : AppColors.adminTextSecondary;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('[${_formatTime(log.timestamp)}]', style: TextStyle(color: AppColors.adminTextMuted)),
                          const SizedBox(width: 10),
                          Text('[${log.type}]', style: TextStyle(color: typeColor, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(log.message, style: TextStyle(color: AppColors.adminTextSecondary, fontSize: 13)),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _thresholdField(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      style: const TextStyle(color: AppColors.adminTextPrimary),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: AppColors.adminTextMuted, fontSize: 12),
        filled: true,
        fillColor: AppColors.adminSurfaceAlt,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}
