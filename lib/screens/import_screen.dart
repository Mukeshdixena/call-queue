import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';
import '../models/contact.dart';
import '../models/import_summary.dart';
import '../providers/queue_provider.dart';
import '../services/import_service.dart';

class ImportScreen extends StatefulWidget {
  final VoidCallback onImportSuccess;

  const ImportScreen({
    super.key,
    required this.onImportSuccess,
  });

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  bool _isPickingFile = false;
  bool _isProcessing = false;
  String? _errorMessage;

  ParsedFilePreview? _preview;
  int? _selectedPhoneColumnIndex;
  int? _selectedNameColumnIndex;

  ImportSummary? _lastImportSummary;

  Future<void> _pickFile() async {
    setState(() {
      _isPickingFile = true;
      _errorMessage = null;
      _lastImportSummary = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['csv', 'xlsx', 'xls'],
        withData: true, // Loads bytes into memory for fast parsing
      );

      if (result != null && result.files.isNotEmpty) {
        final file = result.files.first;
        final preview = await ImportService.parseFile(file);

        // Auto-detect phone and name column indices
        int? autoPhoneIdx;
        int? autoNameIdx;

        for (int i = 0; i < preview.headers.length; i++) {
          final h = preview.headers[i].toLowerCase();
          if (autoPhoneIdx == null &&
              (h.contains('phone') || h.contains('mobile') || h.contains('contact') || h.contains('tel') || h.contains('number'))) {
            autoPhoneIdx = i;
          }
          if (autoNameIdx == null &&
              (h.contains('name') || h.contains('client') || h.contains('customer') || h.contains('person'))) {
            autoNameIdx = i;
          }
        }

        setState(() {
          _preview = preview;
          _selectedPhoneColumnIndex = autoPhoneIdx ?? (preview.headers.isNotEmpty ? 0 : null);
          _selectedNameColumnIndex = autoNameIdx;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      setState(() {
        _isPickingFile = false;
      });
    }
  }

  Future<void> _handleStartImport() async {
    if (_preview == null || _selectedPhoneColumnIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select the Phone Number column.')),
      );
      return;
    }

    // Step 1: Pre-process with remove duplicates to check for duplicates
    final checkResult = ImportService.processRows(
      rows: _preview!.allRows,
      headers: _preview!.headers,
      phoneColumnIndex: _selectedPhoneColumnIndex!,
      nameColumnIndex: _selectedNameColumnIndex,
      duplicateStrategy: DuplicateStrategy.keepDuplicates,
    );

    if (checkResult.duplicateCount > 0) {
      final strategy = await _showDuplicateDialog(checkResult.duplicateCount);
      if (strategy == null || strategy == DuplicateStrategy.cancel) {
        return;
      }
      await _executeImport(strategy);
    } else {
      await _executeImport(DuplicateStrategy.removeDuplicates);
    }
  }

  Future<void> _executeImport(DuplicateStrategy strategy) async {
    setState(() {
      _isProcessing = true;
      _errorMessage = null;
    });

    try {
      final processed = ImportService.processRows(
        rows: _preview!.allRows,
        headers: _preview!.headers,
        phoneColumnIndex: _selectedPhoneColumnIndex!,
        nameColumnIndex: _selectedNameColumnIndex,
        duplicateStrategy: strategy,
      );

      final queueProvider = context.read<QueueProvider>();
      await queueProvider.importContacts(processed.validContacts);

      setState(() {
        _lastImportSummary = processed.summary;
        _preview = null; // Clear active file preview
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Import failed: ${e.toString().replaceAll('Exception: ', '')}';
      });
    } finally {
      setState(() {
        _isProcessing = false;
      });
    }
  }

  Future<DuplicateStrategy?> _showDuplicateDialog(int duplicateCount) {
    return showDialog<DuplicateStrategy>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.copy_rounded, color: Colors.amber),
              const SizedBox(width: 10),
              const Text('Duplicates Detected'),
            ],
          ),
          content: Text(
            'We found $duplicateCount duplicate phone numbers in this file. How would you like to handle them?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, DuplicateStrategy.cancel),
              child: const Text('Cancel'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(ctx, DuplicateStrategy.keepDuplicates),
              child: const Text('Keep Duplicates'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, DuplicateStrategy.removeDuplicates),
              child: const Text('Remove Duplicates'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Import Contacts'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.15),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.table_chart_outlined,
                      size: 28,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Excel (.xlsx) or CSV Files',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Select your contact file from local device storage. Files are parsed 100% offline.',
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Select File Button
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: _isPickingFile || _isProcessing ? null : _pickFile,
                icon: _isPickingFile
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.file_open_rounded),
                label: Text(
                  _isPickingFile ? 'Reading file...' : 'CHOOSE FILE FROM DEVICE',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Error display
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.redAccent.withValues(alpha: 0.4)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.redAccent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.redAccent, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],

            // Import Result Summary Card (Shown after import)
            if (_lastImportSummary != null) ...[
              _buildSummaryCard(theme),
              const SizedBox(height: 16),
            ],

            // Active File Preview & Column Mapping Section
            if (_preview != null) ...[
              _buildFileDetails(theme),
              const SizedBox(height: 16),
              _buildColumnMappingCard(theme),
              const SizedBox(height: 16),
              _buildDataPreviewTable(theme),
              const SizedBox(height: 20),
              // Confirm & Import Button
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _isProcessing ? null : _handleStartImport,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                  ),
                  icon: _isProcessing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: Text(
                    _isProcessing
                        ? 'IMPORTING CONTACTS...'
                        : 'IMPORT ${_preview!.totalRowsCount} CONTACTS TO QUEUE',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryCard(ThemeData theme) {
    final summary = _lastImportSummary!;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF10B981).withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF10B981).withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 24),
              SizedBox(width: 8),
              Text(
                'Import Completed Successfully!',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildSummaryStat('Imported', '${summary.importedCount}', const Color(0xFF10B981)),
              _buildSummaryStat('Duplicates', '${summary.duplicateCount}', Colors.amber),
              _buildSummaryStat('Invalid', '${summary.invalidPhoneCount}', Colors.redAccent),
              _buildSummaryStat('Skipped', '${summary.skippedCount}', Colors.grey),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: widget.onImportSuccess,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('START CALLING QUEUE NOW'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildFileDetails(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: Row(
        children: [
          Icon(
            _preview!.isExcel ? Icons.grid_on_rounded : Icons.description_rounded,
            color: theme.colorScheme.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _preview!.fileName,
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  '${_preview!.totalRowsCount} data rows • ${_preview!.headers.length} columns detected',
                  style: TextStyle(
                    fontSize: 12,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColumnMappingCard(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Column Mapping',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Select which columns map to Phone Number and Name.',
            style: TextStyle(
              fontSize: 12,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 14),

          // Phone Column Dropdown (Required)
          DropdownButtonFormField<int>(
            value: _selectedPhoneColumnIndex,
            decoration: const InputDecoration(
              labelText: 'Phone Number Column * (Required)',
              prefixIcon: Icon(Icons.phone_rounded),
            ),
            items: List.generate(_preview!.headers.length, (index) {
              return DropdownMenuItem<int>(
                value: index,
                child: Text('${_preview!.headers[index]} (Col ${index + 1})'),
              );
            }),
            onChanged: (val) {
              setState(() {
                _selectedPhoneColumnIndex = val;
              });
            },
          ),
          const SizedBox(height: 12),

          // Name Column Dropdown (Optional)
          DropdownButtonFormField<int?>(
            value: _selectedNameColumnIndex,
            decoration: const InputDecoration(
              labelText: 'Contact Name Column (Optional)',
              prefixIcon: Icon(Icons.person_outline),
            ),
            items: [
              const DropdownMenuItem<int?>(
                value: null,
                child: Text('None (Leave name empty)'),
              ),
              ...List.generate(_preview!.headers.length, (index) {
                return DropdownMenuItem<int?>(
                  value: index,
                  child: Text('${_preview!.headers[index]} (Col ${index + 1})'),
                );
              }),
            ],
            onChanged: (val) {
              setState(() {
                _selectedNameColumnIndex = val;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDataPreviewTable(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: 0.15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Data Preview (First 10 Rows)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${_preview!.previewRows.length} rows',
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(
                theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
              ),
              columns: _preview!.headers.map((h) {
                return DataColumn(
                  label: Text(
                    h,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                );
              }).toList(),
              rows: _preview!.previewRows.map((row) {
                return DataRow(
                  cells: List.generate(_preview!.headers.length, (idx) {
                    final cellValue = idx < row.length ? row[idx]?.toString() ?? '' : '';
                    return DataCell(
                      Text(
                        cellValue,
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}
