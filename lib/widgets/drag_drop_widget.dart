import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:html' as html;
import 'dart:async';

/// A reusable drag and drop widget for Excel files (.xlsx, .xls)
///
/// This widget provides a visual area where users can drag and drop Excel files.
/// It validates file types and provides visual feedback during drag operations.
///
/// Features:
/// - Drag and drop functionality for web platforms
/// - File type validation (only .xlsx and .xls files)
/// - Visual feedback for drag over state
/// - Error state display for invalid files
/// - Callback for valid Excel files
/// - Centered box styling
///
/// Example usage:
/// ```dart
/// DragDropWidget(
///   onFileDropped: (file) {
///     print('Valid Excel file dropped: ${file.name}');
///   },
/// )
/// ```
class DragDropWidget extends StatefulWidget {
  /// Callback function called when a valid Excel file is dropped
  final Function(html.File file) onFileDropped;

  /// Height of the drag and drop area
  final double height;

  /// Width of the drag and drop area
  final double width;

  /// Background color of the widget
  final Color backgroundColor;

  /// Border color of the widget
  final Color borderColor;

  /// Text style for the main instruction text
  final TextStyle? textStyle;

  /// Text style for the error message
  final TextStyle? errorTextStyle;

  const DragDropWidget({
    super.key,
    required this.onFileDropped,
    this.height = 200.0,
    this.width = 400.0,
    this.backgroundColor = const Color(0xFFF5F5F5),
    this.borderColor = const Color(0xFFD0D0D0),
    this.textStyle,
    this.errorTextStyle,
  });

  @override
  State<DragDropWidget> createState() => _DragDropWidgetState();
}

class _DragDropWidgetState extends State<DragDropWidget> {
  bool _isDragOver = false;
  bool _showError = false;
  String _errorMessage = '';
  StreamSubscription<html.MouseEvent>? _dragEnterSubscription;
  StreamSubscription<html.MouseEvent>? _dragLeaveSubscription;
  StreamSubscription<html.MouseEvent>? _dropSubscription;
  StreamSubscription<html.Event>? _dragOverSubscription;
  late html.Element _dropZone;

  @override
  void initState() {
    super.initState();
    if (kIsWeb) {
      _setupDragAndDrop();
    }
  }

  @override
  void dispose() {
    _cleanupSubscriptions();
    super.dispose();
  }

  void _setupDragAndDrop() {
    // Use the existing drag-drop-zone element from HTML instead of creating one
    _dropZone = html.document.getElementById('drag-drop-zone')!;

    // Set up event listeners
    _setupEventListeners();
  }

  void _setupEventListeners() {
    // Set up event listeners on the drop zone
    _dropZone.addEventListener('dragenter', (event) {
      event.preventDefault();
      event.stopPropagation();
      _onDragEnter();
    });

    _dropZone.addEventListener('dragover', (event) {
      event.preventDefault();
      event.stopPropagation();
      _onDragOver();
    });

    _dropZone.addEventListener('dragleave', (event) {
      event.preventDefault();
      event.stopPropagation();
      _onDragLeave();
    });

    _dropZone.addEventListener('drop', (event) {
      event.preventDefault();
      event.stopPropagation();
      _onDrop(event as html.MouseEvent);
    });

    // Also prevent default behavior at document level
    html.document.addEventListener('dragenter', (event) {
      event.preventDefault();
      event.stopPropagation();
    });

    html.document.addEventListener('dragover', (event) {
      event.preventDefault();
      event.stopPropagation();
    });

    html.document.addEventListener('dragleave', (event) {
      event.preventDefault();
      event.stopPropagation();
    });

    html.document.addEventListener('drop', (event) {
      event.preventDefault();
      event.stopPropagation();
    });
  }

  void _cleanupSubscriptions() {
    _dragEnterSubscription?.cancel();
    _dragLeaveSubscription?.cancel();
    _dropSubscription?.cancel();
    _dragOverSubscription?.cancel();

    // Remove the drop zone element
    _dropZone.remove();
  }

  void _onDragEnter() {
    if (!_isDragOver) {
      setState(() {
        _isDragOver = true;
        _showError = false;
      });
    }
  }

  void _onDragOver() {
    if (!_isDragOver) {
      setState(() {
        _isDragOver = true;
      });
    }
  }

  void _onDragLeave() {
    if (_isDragOver) {
      setState(() {
        _isDragOver = false;
      });
    }
  }

  void _onDrop(html.MouseEvent event) {
    setState(() {
      _isDragOver = false;
    });

    final dataTransfer = event.dataTransfer;
    if (dataTransfer != null && dataTransfer.files != null) {
      final files = dataTransfer.files!;

      if (files.isNotEmpty) {
        final file = files[0];

        // Validate file type
        if (_isValidExcelFile(file)) {
          setState(() {
            _showError = false;
          });
          widget.onFileDropped(file);
        } else {
          setState(() {
            _showError = true;
            _errorMessage = 'Drop valid file types';
          });
        }
      }
    }
  }

  bool _isValidExcelFile(html.File file) {
    final fileName = file.name.toLowerCase();
    return fileName.endsWith('.xlsx') || fileName.endsWith('.xls');
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: widget.backgroundColor,
          border: Border.all(color: widget.borderColor),
          borderRadius: BorderRadius.circular(8.0),
        ),
        child: const Center(
          child: Text(
            'Drag and drop is only supported on web platforms',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );
    }

    return Container(
      height: widget.height,
      width: widget.width,
      decoration: BoxDecoration(
        color: _isDragOver
            ? widget.backgroundColor.withOpacity(0.8)
            : widget.backgroundColor,
        border: Border.all(
          color: _showError
              ? Colors.red
              : _isDragOver
                  ? Colors.blue
                  : widget.borderColor,
          width: _isDragOver ? 2.0 : 1.0,
        ),
        borderRadius: BorderRadius.circular(8.0),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _showError ? Icons.error : Icons.cloud_upload,
              size: 48.0,
              color: _showError
                  ? Colors.red
                  : _isDragOver
                      ? Colors.blue
                      : Colors.grey,
            ),
            const SizedBox(height: 16.0),
            Text(
              _showError ? _errorMessage : 'Drag and drop file here',
              style: _showError
                  ? (widget.errorTextStyle ??
                      const TextStyle(color: Colors.red, fontSize: 16.0))
                  : (widget.textStyle ??
                      const TextStyle(color: Colors.black54, fontSize: 16.0)),
              textAlign: TextAlign.center,
            ),
            if (_showError) ...[
              const SizedBox(height: 8.0),
              Text(
                'Supported formats: .xlsx, .xls',
                style: widget.errorTextStyle ??
                    const TextStyle(color: Colors.red, fontSize: 12.0),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
