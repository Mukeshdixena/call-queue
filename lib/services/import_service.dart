import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:excel/excel.dart';
import 'package:file_picker/file_picker.dart';
import 'package:uuid/uuid.dart';

import '../models/contact.dart';
import '../models/call_status.dart';
import '../models/import_summary.dart';
import '../utils/phone_utils.dart';

enum DuplicateStrategy {
  removeDuplicates,
  keepDuplicates,
  cancel,
}

class ParsedFilePreview {
  final String fileName;
  final List<String> headers;
  final List<List<dynamic>> previewRows;
  final int totalRowsCount;
  final List<List<dynamic>> allRows;
  final bool isExcel;

  ParsedFilePreview({
    required this.fileName,
    required this.headers,
    required this.previewRows,
    required this.totalRowsCount,
    required this.allRows,
    required this.isExcel,
  });
}

class ImportService {
  static const _uuid = Uuid();

  /// Reads and parses an uploaded CSV or XLSX file, providing headers and preview rows.
  static Future<ParsedFilePreview> parseFile(PlatformFile file) async {
    final fileName = file.name;
    final extension = file.extension?.toLowerCase() ?? '';

    List<List<dynamic>> allRows = [];
    bool isExcel = false;

    if (extension == 'csv' || fileName.toLowerCase().endsWith('.csv')) {
      isExcel = false;
      allRows = await _parseCsv(file);
    } else if (extension == 'xlsx' || extension == 'xls' || fileName.toLowerCase().endsWith('.xlsx')) {
      isExcel = true;
      allRows = await _parseExcel(file);
    } else {
      throw Exception('Unsupported file format. Please upload a .csv or .xlsx file.');
    }

    if (allRows.isEmpty) {
      throw Exception('The selected file is completely empty.');
    }

    // Filter out completely blank rows
    final cleanedRows = allRows.where((row) {
      return row.any((cell) => cell != null && cell.toString().trim().isNotEmpty);
    }).toList();

    if (cleanedRows.isEmpty) {
      throw Exception('The file contains no readable data rows.');
    }

    // First row is assumed to be headers
    final rawHeaders = cleanedRows.first;
    final List<String> headers = [];
    for (int i = 0; i < rawHeaders.length; i++) {
      final headerStr = rawHeaders[i]?.toString().trim() ?? '';
      headers.add(headerStr.isNotEmpty ? headerStr : 'Column ${i + 1}');
    }

    final dataRows = cleanedRows.length > 1 ? cleanedRows.sublist(1) : <List<dynamic>>[];
    final previewRows = dataRows.take(10).toList();

    return ParsedFilePreview(
      fileName: fileName,
      headers: headers,
      previewRows: previewRows,
      totalRowsCount: dataRows.length,
      allRows: dataRows,
      isExcel: isExcel,
    );
  }

  static Future<List<List<dynamic>>> _parseCsv(PlatformFile file) async {
    String csvString;
    if (file.bytes != null) {
      csvString = utf8.decode(file.bytes!, allowMalformed: true);
    } else if (file.path != null) {
      final fileObj = File(file.path!);
      final bytes = await fileObj.readAsBytes();
      csvString = utf8.decode(bytes, allowMalformed: true);
    } else {
      throw Exception('Unable to access CSV file content.');
    }

    // Parse CSV with flexible line endings
    final rows = const CsvToListConverter(
      shouldParseNumbers: false,
      allowInvalid: true,
      eol: '\n',
    ).convert(csvString.replaceAll('\r\n', '\n').replaceAll('\r', '\n'));

    return rows;
  }

  static Future<List<List<dynamic>>> _parseExcel(PlatformFile file) async {
    List<int> bytes;
    if (file.bytes != null) {
      bytes = file.bytes!;
    } else if (file.path != null) {
      final fileObj = File(file.path!);
      bytes = await fileObj.readAsBytes();
    } else {
      throw Exception('Unable to access Excel file content.');
    }

    final excel = Excel.decodeBytes(bytes);
    if (excel.tables.isEmpty) {
      throw Exception('No tables or sheets found in Excel file.');
    }

    // Use the first sheet with data
    Sheet? activeSheet;
    for (final table in excel.tables.keys) {
      if (excel.tables[table] != null && excel.tables[table]!.maxRows > 0) {
        activeSheet = excel.tables[table];
        break;
      }
    }

    if (activeSheet == null) {
      throw Exception('Excel sheet is empty.');
    }

    final List<List<dynamic>> rows = [];
    for (final row in activeSheet.rows) {
      final rowData = row.map((cell) => cell?.value?.toString() ?? '').toList();
      rows.add(rowData);
    }

    return rows;
  }

  /// Converts parsed data rows into Contacts based on user column selection and duplicate strategy.
  static ({
    List<Contact> validContacts,
    ImportSummary summary,
    int duplicateCount,
  }) processRows({
    required List<List<dynamic>> rows,
    required List<String> headers,
    required int phoneColumnIndex,
    int? nameColumnIndex,
    required DuplicateStrategy duplicateStrategy,
  }) {
    if (phoneColumnIndex < 0 || phoneColumnIndex >= headers.length) {
      throw Exception('Invalid phone number column index.');
    }

    final now = DateTime.now();
    final List<Contact> validContacts = [];
    final Set<String> seenNormalizedPhones = {};
    final List<String> errors = [];

    int skippedCount = 0;
    int invalidPhoneCount = 0;
    int duplicateCount = 0;

    for (int i = 0; i < rows.length; i++) {
      final row = rows[i];
      if (row.isEmpty) {
        skippedCount++;
        continue;
      }

      // Extract phone
      final rawPhone = (phoneColumnIndex < row.length)
          ? row[phoneColumnIndex]?.toString().trim() ?? ''
          : '';

      if (rawPhone.isEmpty) {
        skippedCount++;
        continue;
      }

      if (!PhoneUtils.isValidPhoneNumber(rawPhone)) {
        invalidPhoneCount++;
        errors.add('Row ${i + 2}: Invalid phone number "$rawPhone"');
        continue;
      }

      final normalizedPhone = PhoneUtils.normalizeForDuplicateDetection(rawPhone);

      // Duplicate detection
      if (seenNormalizedPhones.contains(normalizedPhone)) {
        duplicateCount++;
        if (duplicateStrategy == DuplicateStrategy.removeDuplicates) {
          continue; // Skip duplicate
        }
      } else {
        seenNormalizedPhones.add(normalizedPhone);
      }

      // Extract name (optional)
      String name = '';
      if (nameColumnIndex != null &&
          nameColumnIndex >= 0 &&
          nameColumnIndex < row.length) {
        name = row[nameColumnIndex]?.toString().trim() ?? '';
      }

      // Extract original data preserving all columns
      final Map<String, dynamic> originalData = {};
      for (int c = 0; c < headers.length; c++) {
        final colName = headers[c];
        final colValue = c < row.length ? row[c]?.toString() ?? '' : '';
        originalData[colName] = colValue;
      }

      final contact = Contact(
        id: _uuid.v4(),
        name: name,
        phone: PhoneUtils.cleanForDialer(rawPhone),
        status: CallStatus.pending,
        notes: '',
        lastCalledAt: null,
        callCount: 0,
        importedAt: now,
        originalData: originalData,
      );

      validContacts.add(contact);
    }

    final summary = ImportSummary(
      totalRowsInFile: rows.length,
      validRowsCount: validContacts.length,
      importedCount: validContacts.length,
      skippedCount: skippedCount,
      invalidPhoneCount: invalidPhoneCount,
      duplicateCount: duplicateCount,
      errorMessages: errors,
    );

    return (
      validContacts: validContacts,
      summary: summary,
      duplicateCount: duplicateCount,
    );
  }
}
