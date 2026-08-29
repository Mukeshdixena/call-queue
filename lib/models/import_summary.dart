class ImportSummary {
  final int totalRowsInFile;
  final int validRowsCount;
  final int importedCount;
  final int skippedCount;
  final int invalidPhoneCount;
  final int duplicateCount;
  final List<String> errorMessages;

  const ImportSummary({
    required this.totalRowsInFile,
    required this.validRowsCount,
    required this.importedCount,
    required this.skippedCount,
    required this.invalidPhoneCount,
    required this.duplicateCount,
    this.errorMessages = const [],
  });

  bool get hasErrors => invalidPhoneCount > 0 || skippedCount > 0;
}
