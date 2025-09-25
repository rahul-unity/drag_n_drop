import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:html' as html;
import 'dart:typed_data';
import 'dart:async';
import 'package:excel/excel.dart' as excel;
import 'widgets/drag_drop_widget.dart';
import 'services/excel_service.dart';
import 'widgets/page1.dart';

void main() {
  runApp(const DragNDropExcelReaderApp());
}

class DragNDropExcelReaderApp extends StatelessWidget {
  const DragNDropExcelReaderApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Excel File Reader',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ExcelReaderHomePage(),
    );
  }
}

class ExcelReaderHomePage extends StatefulWidget {
  const ExcelReaderHomePage({super.key});

  @override
  State<ExcelReaderHomePage> createState() => _ExcelReaderHomePageState();
}

class _ExcelReaderHomePageState extends State<ExcelReaderHomePage> {
  bool _isLoading = false;
  int? _recordCount;
  String? _errorMessage;
  final ExcelService _excelService = ExcelService();

  Future<void> _handleFileDropped(html.File file) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _recordCount = null;
    });

    try {
      // Convert html.File to bytes for processing
      final completer = Completer<Uint8List>();
      final fileReader = html.FileReader();

      fileReader.onLoad.listen((e) {
        completer.complete(fileReader.result as Uint8List);
      });

      fileReader.onError.listen((e) {
        completer.completeError('Error reading file');
      });

      fileReader.readAsArrayBuffer(file);

      final bytes = await completer.future;

      // For web platform, we need to use a different approach
      // since ExcelService expects dart:io File which isn't available on web
      if (kIsWeb) {
        // Use the excel package directly with bytes
        final excelFile = excel.Excel.decodeBytes(bytes);

        if (excelFile.sheets.isEmpty) {
          throw Exception('Excel file contains no sheets');
        }

        final sheetName = excelFile.sheets.keys.first;
        final sheet = excelFile.sheets[sheetName];

        if (sheet == null) {
          throw Exception('First sheet is null or corrupted');
        }

        // Count rows with actual data
        int recordCount = 0;
        for (var row in sheet.rows) {
          if (_hasDataInRow(row)) {
            recordCount++;
          }
        }

        setState(() {
          _recordCount = recordCount;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error processing file: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  bool _hasDataInRow(List<excel.Data?> row) {
    return row.any((cell) =>
        cell != null &&
        cell.value != null &&
        cell.value.toString().trim().isNotEmpty);
  }

  void _resetState() {
    setState(() {
      _isLoading = false;
      _recordCount = null;
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Excel File Reader'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // Drag and Drop Widget
              DragDropWidget(
                onFileDropped: _handleFileDropped,
                height: 300.0,
                width: 500.0,
              ),

              const SizedBox(height: 30),

              // Loading Indicator
              if (_isLoading) const CircularProgressIndicator(),

              // Record Count Display
              if (_recordCount != null && !_isLoading)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    border: Border.all(color: Colors.green.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Total Records: $_recordCount',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  ),
                ),

              // Error Message Display
              if (_errorMessage != null && !_isLoading)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.red.shade800,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

              const SizedBox(height: 20),

              // Reset Button (only show when there's data or error)
              if ((_recordCount != null || _errorMessage != null) &&
                  !_isLoading)
                ElevatedButton.icon(
                  onPressed: _resetState,
                  icon: const Icon(Icons.refresh),
                  label: const Text('Process Another File'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
