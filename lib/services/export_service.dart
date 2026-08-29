import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:intl/intl.dart';

import '../models/contact.dart';

class ExportService {
  /// Exports all contacts to a CSV file and triggers the Android Share Sheet.
  static Future<void> exportAndShareCsv(List<Contact> contacts) async {
    if (contacts.isEmpty) {
      throw Exception('No contacts available to export.');
    }

    final csvData = _buildCsvData(contacts);
    final csvString = const ListToCsvConverter().convert(csvData);

    final tempDir = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final filePath = '${tempDir.path}/call_queue_export_$timestamp.csv';

    final file = File(filePath);
    await file.writeAsString(csvString);

    await Share.shareXFiles(
      [XFile(filePath)],
      subject: 'Call Queue Export - $timestamp',
      text: 'Exported ${contacts.length} contacts with calling outcomes and notes.',
    );
  }

  /// Exports all contacts to an Excel (.xlsx) file and triggers the Android Share Sheet.
  static Future<void> exportAndShareExcel(List<Contact> contacts) async {
    if (contacts.isEmpty) {
      throw Exception('No contacts available to export.');
    }

    final excel = Excel.createExcel();
    final Sheet sheetObject = excel['Call Queue Results'];
    excel.delete('Sheet1'); // Remove default sheet

    final tableData = _buildCsvData(contacts);

    for (int r = 0; r < tableData.length; r++) {
      final row = tableData[r];
      for (int c = 0; c < row.length; c++) {
        final cell = sheetObject.cell(
          CellIndex.indexByColumnRow(columnIndex: c, rowIndex: r),
        );
        cell.value = TextCellValue(row[c]?.toString() ?? '');
      }
    }

    final fileBytes = excel.save();
    if (fileBytes == null) {
      throw Exception('Failed to generate Excel file.');
    }

    final tempDir = await getTemporaryDirectory();
    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final filePath = '${tempDir.path}/call_queue_export_$timestamp.xlsx';

    final file = File(filePath);
    await file.writeAsBytes(fileBytes);

    await Share.shareXFiles(
      [XFile(filePath)],
      subject: 'Call Queue Export - $timestamp',
      text: 'Exported ${contacts.length} contacts with calling outcomes and notes.',
    );
  }

  static List<List<dynamic>> _buildCsvData(List<Contact> contacts) {
    // Gather all unique original columns across contacts
    final Set<String> originalHeaders = {};
    for (final contact in contacts) {
      originalHeaders.addAll(contact.originalData.keys);
    }

    final List<String> headers = [
      'Name',
      'Phone Number',
      'Call Status',
      'Notes',
      'Last Called At',
      'Call Count',
      'Imported At',
      ...originalHeaders.where((h) => h.toLowerCase() != 'name' && h.toLowerCase() != 'phone'),
    ];

    final List<List<dynamic>> rows = [headers];

    final dateFormat = DateFormat('yyyy-MM-dd HH:mm:ss');

    for (final contact in contacts) {
      final List<dynamic> row = [
        contact.name,
        contact.phone,
        contact.status.label,
        contact.notes,
        contact.lastCalledAt != null ? dateFormat.format(contact.lastCalledAt!) : '',
        contact.callCount,
        dateFormat.format(contact.importedAt),
      ];

      for (final origHeader in originalHeaders) {
        if (origHeader.toLowerCase() != 'name' && origHeader.toLowerCase() != 'phone') {
          row.add(contact.originalData[origHeader]?.toString() ?? '');
        }
      }

      rows.add(row);
    }

    return rows;
  }
}
