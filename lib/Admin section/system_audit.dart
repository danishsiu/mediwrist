import 'package:flutter/material.dart';
import '../admin_service.dart';
import '../audit_service.dart';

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
    return "${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}:${d.second.toString().padLeft(2, '0')}";
  }

  // UC 6.0 Alternative Flow: reject illogical ranges (e.g. min threshold
  // higher than max) with a validation error instead of committing them.
  String? _validateThresholds(int minHr, int maxHr, int minSpo2) {
    if (minHr >= maxHr) {
      return 'Min Heart Rate must be lower than Max Heart Rate.';
    }
    if (minHr < 0 || maxHr > 300) {
      return 'Heart rate values must be within a realistic range (0-300 BPM).';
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
        const SnackBar(content: Text('Please enter valid numbers for all fields'), backgroundColor: Colors.redAccent),
      );
      return;
    }

    final validationError = _validateThresholds(minHr, maxHr, minSpo2);
    if (validationError != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(validationError), backgroundColor: Colors.redAccent),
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
          const SnackBar(content: Text('Global alert thresholds updated'), backgroundColor: Colors.cyan),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save: $e'), backgroundColor: Colors.redAccent),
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
          const Text('System & Audit', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text('Global alert configuration and real-time operations trail.', style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 14)),
          const SizedBox(height: 24),

          // --- Global Alert Thresholds ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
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
                    const Row(
                      children: [
                        Icon(Icons.tune_rounded, color: Colors.cyanAccent, size: 22),
                        SizedBox(width: 10),
                        Text('Global Alert Thresholds', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Applies fleet-wide — vitals outside these ranges flag as abnormal for every patient.',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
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
                          backgroundColor: Colors.cyan.withValues(alpha: 0.15),
                          foregroundColor: Colors.cyanAccent,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        onPressed: _savingThresholds ? null : _saveThresholds,
                        icon: _savingThresholds
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.cyanAccent))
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
          const Text('Audit Trail', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 12),

          // UC 7.0 Alternative Flow: search/filter input to narrow logs by
          // specific user action keywords (e.g. "unpair", "threshold", "grant").
          TextField(
            controller: _auditSearchController,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            onChanged: (value) => setState(() => _auditQuery = value.trim().toLowerCase()),
            decoration: InputDecoration(
              hintText: 'Search audit log (e.g. unlink, threshold, admin)',
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 13),
              prefixIcon: const Icon(Icons.search, color: Colors.white38, size: 18),
              suffixIcon: _auditQuery.isEmpty
                  ? null
                  : IconButton(
                icon: const Icon(Icons.clear, color: Colors.white38, size: 18),
                onPressed: () {
                  _auditSearchController.clear();
                  setState(() => _auditQuery = '');
                },
              ),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            ),
          ),
          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF020617).withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white10),
            ),
            child: StreamBuilder<List<AuditEntry>>(
              stream: _auditService.auditStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator(color: Colors.cyanAccent)),
                  );
                }

                if (snapshot.hasError) {
                  return Text('Failed to load audit log: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent));
                }

                final logs = snapshot.data ?? [];
                final filteredLogs = _auditQuery.isEmpty
                    ? logs
                    : logs.where((log) {
                  return log.type.toLowerCase().contains(_auditQuery) ||
                      log.message.toLowerCase().contains(_auditQuery);
                }).toList();

                if (logs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('No audit events logged yet.', style: TextStyle(color: Colors.white38)),
                  );
                }

                if (filteredLogs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Text('No audit events match your search.', style: TextStyle(color: Colors.white38)),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredLogs.length,
                  itemBuilder: (context, index) {
                    final log = filteredLogs[index];
                    Color typeColor = log.type == 'ALERT'
                        ? Colors.orangeAccent
                        : log.type == 'SYNC'
                        ? Colors.blueAccent
                        : log.type == 'SYSTEM'
                        ? Colors.purpleAccent
                        : Colors.cyanAccent;

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('[${_formatTime(log.timestamp)}]', style: const TextStyle(fontFamily: 'Courier', color: Colors.white38)),
                          const SizedBox(width: 10),
                          Text('[${log.type}]', style: TextStyle(fontFamily: 'Courier', color: typeColor, fontWeight: FontWeight.bold)),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(log.message, style: const TextStyle(fontFamily: 'Courier', color: Colors.white38, fontSize: 13)),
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
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white38, fontSize: 12),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.04),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}