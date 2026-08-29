import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/queue_provider.dart';
import '../services/export_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExporting = false;

  Future<void> _exportCsv(QueueProvider provider) async {
    if (provider.allContacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contacts available to export.')),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      await ExportService.exportAndShareCsv(provider.allContacts);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _exportExcel(QueueProvider provider) async {
    if (provider.allContacts.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No contacts available to export.')),
      );
      return;
    }

    setState(() => _isExporting = true);
    try {
      await ExportService.exportAndShareExcel(provider.allContacts);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Export failed: $e'), backgroundColor: Colors.redAccent),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  void _confirmResetHistory(BuildContext context, QueueProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Reset Call History?'),
          content: const Text(
            'This will reset all contacts back to "Pending" status and clear all logged notes and call counts. Your imported contacts will remain in the database.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                Navigator.pop(ctx);
                await provider.resetAllHistory();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Call history reset to Pending.')),
                  );
                }
              },
              child: const Text('Reset History'),
            ),
          ],
        );
      },
    );
  }

  void _confirmDeleteAll(BuildContext context, QueueProvider provider) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              SizedBox(width: 8),
              Text('Delete All Local Data'),
            ],
          ),
          content: const Text(
            'Are you sure? This will permanently delete all contacts and call history stored on this device.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
              onPressed: () async {
                Navigator.pop(ctx);
                await provider.deleteAllData();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('All local contacts and data permanently cleared.')),
                  );
                }
              },
              child: const Text('Delete All Data'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<QueueProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings & Data'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Privacy Notice Banner
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.3)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.shield_outlined, color: Color(0xFF10B981), size: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '100% Offline & Private',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Your contacts and call history are stored only on this device. They are not uploaded to a server.',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Storage Statistics
          _buildSectionHeader('Local Storage'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  _buildSettingRow(
                    icon: Icons.contacts_rounded,
                    title: 'Total Contacts in Database',
                    value: '${provider.totalContacts}',
                  ),
                  const Divider(height: 20),
                  _buildSettingRow(
                    icon: Icons.check_circle_outline_rounded,
                    title: 'Processed Contacts',
                    value: '${provider.processedContactsCount}',
                  ),
                  const Divider(height: 20),
                  _buildSettingRow(
                    icon: Icons.pending_actions_rounded,
                    title: 'Pending in Queue',
                    value: '${provider.pendingContactsCount}',
                  ),
                  const Divider(height: 20),
                  _buildSettingRow(
                    icon: Icons.storage_rounded,
                    title: 'Storage Engine',
                    value: 'SQLite (Encrypted local sandbox)',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),

          // Export Section
          _buildSectionHeader('Export Results'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.table_view_rounded, color: Color(0xFF0284C7)),
                  title: const Text('Export to CSV File'),
                  subtitle: const Text('Includes all original columns, statuses, notes & timestamps'),
                  trailing: _isExporting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.share_rounded),
                  onTap: _isExporting ? null : () => _exportCsv(provider),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.grid_on_rounded, color: Color(0xFF10B981)),
                  title: const Text('Export to Excel (.xlsx)'),
                  subtitle: const Text('Formatted spreadsheet ready for Excel/Sheets'),
                  trailing: const Icon(Icons.share_rounded),
                  onTap: _isExporting ? null : () => _exportExcel(provider),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Data Management Actions
          _buildSectionHeader('Data Management'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.restart_alt_rounded, color: Colors.orangeAccent),
                  title: const Text('Reset Call History'),
                  subtitle: const Text('Resets all statuses to Pending, clears notes'),
                  onTap: () => _confirmResetHistory(context, provider),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.delete_forever_rounded, color: Colors.redAccent),
                  title: const Text(
                    'Delete All Local Data',
                    style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold),
                  ),
                  subtitle: const Text('Permanently wipe all contacts and history from device'),
                  onTap: () => _confirmDeleteAll(context, provider),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // App Info
          _buildSectionHeader('App Info'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  _buildSettingRow(
                    icon: Icons.info_outline_rounded,
                    title: 'App Name',
                    value: 'Call Queue',
                  ),
                  const Divider(height: 20),
                  _buildSettingRow(
                    icon: Icons.tag_rounded,
                    title: 'Version',
                    value: '1.0.0 (Phase 1 Local Prototype)',
                  ),
                  const Divider(height: 20),
                  _buildSettingRow(
                    icon: Icons.lock_outline_rounded,
                    title: 'Authentication',
                    value: 'None (Offline Mode)',
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingRow({
    required IconData icon,
    required String title,
    required String value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
          ),
        ),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
