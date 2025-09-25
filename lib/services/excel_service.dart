import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';

/// Custom exception for Excel service errors
class ExcelServiceException implements Exception {
  final String message;
  final String? details;

  ExcelServiceException(this.message, [this.details]);

  @override
  String toString() => details != null ? '$message: $details' : message;
}

/// Singleton service for reading Excel files and counting records
class ExcelService {
  static ExcelService? _instance;

  /// Private constructor for singleton pattern
  ExcelService._();

  /// Factory constructor to get the singleton instance
  factory ExcelService() {
    _instance ??= ExcelService._();
    return _instance!;
  }

  /// Reads an Excel file and returns the count of records (rows with data)
  ///
  /// [file] - The Excel file to read (File object)
  /// Returns a Future<int> with the count of data rows in the first sheet
  ///
  /// Throws [ExcelServiceException] for various error conditions:
  /// - Invalid file format
  /// - Corrupted Excel file
  /// - Empty workbook or no sheets
  /// - File access errors
  Future<int> getRecordCount(File file) async {
    try {
      // Validate file exists and is readable
      if (!await file.exists()) {
        throw ExcelServiceException('File does not exist', file.path);
      }

      // Read file bytes
      final bytes = await file.readAsBytes();

      // Decode the Excel file
      final excel = Excel.decodeBytes(bytes);

      // Check if workbook has any sheets
      if (excel.sheets.isEmpty) {
        throw ExcelServiceException('Excel file contains no sheets');
      }

      // Get the first sheet
      final sheetName = excel.sheets.keys.first;
      final sheet = excel.sheets[sheetName];

      if (sheet == null) {
        throw ExcelServiceException('First sheet is null or corrupted');
      }

      // Count rows with actual data
      int recordCount = 0;

      // Iterate through all rows in the sheet
      for (var row in sheet.rows) {
        // Check if row has any non-empty cells
        if (_hasDataInRow(row)) {
          recordCount++;
        }
      }

      return recordCount;
    } catch (e) {
      // Re-throw ExcelServiceException as-is
      if (e is ExcelServiceException) {
        rethrow;
      }

      // Handle other exceptions
      if (e is FileSystemException) {
        throw ExcelServiceException('File access error', e.message);
      }

      // Handle Excel decoding errors
      throw ExcelServiceException('Failed to read Excel file', e.toString());
    }
  }

  /// Helper method to check if a row contains any data
  bool _hasDataInRow(List<Data?> row) {
    return row.any((cell) =>
        cell != null &&
        cell.value != null &&
        cell.value.toString().trim().isNotEmpty);
  }

  /// Validates if a file is a supported Excel format
  ///
  /// [file] - The file to validate
  /// Returns true if the file has a supported Excel extension
  static bool isValidExcelFile(File file) {
    final fileName = file.path.toLowerCase();
    return fileName.endsWith('.xlsx') || fileName.endsWith('.xls');
  }

  /// Gets detailed information about an Excel file
  ///
  /// [file] - The Excel file to analyze
  /// Returns a Future with Excel file information
  ///
  /// Throws [ExcelServiceException] for file access or format errors
  Future<ExcelFileInfo> getExcelFileInfo(File file) async {
    try {
      if (!await file.exists()) {
        throw ExcelServiceException('File does not exist', file.path);
      }

      final bytes = await file.readAsBytes();
      final excel = Excel.decodeBytes(bytes);

      if (excel.sheets.isEmpty) {
        throw ExcelServiceException('Excel file contains no sheets');
      }

      final sheetName = excel.sheets.keys.first;
      final sheet = excel.sheets[sheetName];

      if (sheet == null) {
        throw ExcelServiceException('First sheet is null or corrupted');
      }

      int totalRows = sheet.rows.length;
      int dataRows = 0;

      for (var row in sheet.rows) {
        if (_hasDataInRow(row)) {
          dataRows++;
        }
      }

      return ExcelFileInfo(
        fileName: file.path.split('/').last,
        sheetName: sheetName,
        totalRows: totalRows,
        dataRows: dataRows,
        columns: sheet.rows.isNotEmpty ? sheet.rows.first.length : 0,
      );
    } catch (e) {
      if (e is ExcelServiceException) {
        rethrow;
      }
      throw ExcelServiceException('Failed to analyze Excel file', e.toString());
    }
  }
}

/// Data class containing Excel file information
class ExcelFileInfo {
  final String fileName;
  final String sheetName;
  final int totalRows;
  final int dataRows;
  final int columns;

  ExcelFileInfo({
    required this.fileName,
    required this.sheetName,
    required this.totalRows,
    required this.dataRows,
    required this.columns,
  });

  @override
  String toString() {
    return 'ExcelFileInfo('
        'fileName: $fileName, '
        'sheetName: $sheetName, '
        'totalRows: $totalRows, '
        'dataRows: $dataRows, '
        'columns: $columns)';
  }
}

/// Usage Examples:
///
/// ```dart
/// // Get singleton instance
/// final excelService = ExcelService();
///
/// // Read record count from Excel file
/// try {
///   final file = File('path/to/excel/file.xlsx');
///   final recordCount = await excelService.getRecordCount(file);
///   print('Total records: $recordCount');
/// } catch (e) {
///   print('Error reading Excel file: $e');
/// }
///
/// // Get detailed file information
/// try {
///   final file = File('path/to/excel/file.xlsx');
///   final info = await excelService.getExcelFileInfo(file);
///   print('File: ${info.fileName}');
///   print('Sheet: ${info.sheetName}');
///   print('Data rows: ${info.dataRows}');
///   print('Total columns: ${info.columns}');
/// } catch (e) {
///   print('Error analyzing Excel file: $e');
/// }
///
/// // Validate file format
/// final file = File('document.xlsx');
/// if (ExcelService.isValidExcelFile(file)) {
///   print('Valid Excel file');
/// } else {
///   print('Invalid file format');
/// }
