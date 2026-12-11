import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../domain/entities/annual_report_entry.dart';
import '../../domain/repositories/enrollment_repository.dart';

class AnnualReportProvider with ChangeNotifier {
  final EnrollmentRepository _repository;

  AnnualReportProvider(this._repository);

  int _selectedYear = DateTime.now().year;
  int get selectedYear => _selectedYear;

  List<int> _availableYears = [];
  List<int> get availableYears => _availableYears;

  List<AnnualReportEntry> _entries = [];
  List<AnnualReportEntry> get entries => _entries;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  // ── public API ────────────────────────────────────────────────────────────

  Future<void> loadReport(int year) async {
    _selectedYear = year;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Load available years on first call (or if empty)
      if (_availableYears.isEmpty) {
        _availableYears = await _repository.getDistinctEnrollmentYears();
        // Ensure selectedYear is in the list; if not, use the first available
        if (_availableYears.isNotEmpty && !_availableYears.contains(_selectedYear)) {
          _selectedYear = _availableYears.first;
        }
      }
      final rows = await _repository.getEnrollmentsByYear(_selectedYear);
      _entries = _groupRows(rows);
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Exports the annual report as a PDF using the system print/save dialog.
  Future<void> exportToPdf({required String instituteName}) async {
    final doc = pw.Document();

    final reportTitle = 'Annual Student Enrollment Report - $_selectedYear';

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (pw.Context context) {
          return [
            _buildPdfHeader(instituteName, reportTitle),
            pw.SizedBox(height: 20),
            _buildPdfTable(),
          ];
        },
        footer: (pw.Context context) => pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated: ${DateTime.now().toLocal().toString().split('.').first}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
            pw.Text(
              'Page ${context.pageNumber} of ${context.pagesCount}',
              style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
            ),
          ],
        ),
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => doc.save(),
      name: 'Annual_Report_$_selectedYear.pdf',
    );
  }

  // ── grouping ──────────────────────────────────────────────────────────────

  List<AnnualReportEntry> _groupRows(List<Map<String, dynamic>> rows) {
    final Map<int, _StudentBatchAccumulator> map = {};

    for (final row in rows) {
      final studentId = row['student_id'] as int;
      final acc = map.putIfAbsent(
        studentId,
        () => _StudentBatchAccumulator(
          studentId: studentId,
          studentName: row['student_name'] as String? ?? '[Deleted Student]',
          phone: row['phone'] as String?,
        ),
      );

      final batchId = row['batch_id'] as int?;
      final isActive = row['leave_date'] == null;
      final batchInfo = BatchInfo(
        batchId: batchId,
        batchName: row['batch_name_snapshot'] as String?,
        studentClass: row['student_class'] as String?,
        scheduleDays: row['schedule_days'] as String?,
        timeSlot: row['time_slot'] as String?,
      );

      acc.addOrUpdateBatch(batchInfo, isActive: isActive);
    }

    return map.values.map((acc) => acc.toEntry()).toList();
  }

  // ── PDF builder helpers ───────────────────────────────────────────────────

  pw.Widget _buildPdfHeader(String instituteName, String title) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          instituteName,
          style: pw.TextStyle(
            fontSize: 22,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.blue900,
          ),
          maxLines: 2,
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 18,
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.grey800,
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Generated on: ${DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.now())}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
            pw.Text(
              'Total Students: ${_entries.length}',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
            ),
          ],
        ),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Report Year: $_selectedYear',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
            ),
          ],
        ),
        pw.SizedBox(height: 10),
        pw.Divider(color: PdfColors.grey400),
      ],
    );
  }

  pw.Widget _buildPdfTable() {
    final headers = ['#', 'Name', 'Phone', 'Class', 'Batch', 'Schedule'];
    final colWidths = <int, pw.TableColumnWidth>{
      0: const pw.FixedColumnWidth(24),
      1: const pw.FlexColumnWidth(2.5),
      2: const pw.FlexColumnWidth(2),
      3: const pw.FlexColumnWidth(1.5),
      4: const pw.FlexColumnWidth(2),
      5: const pw.FlexColumnWidth(2),
    };
    const cellPad = pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5);
    final headerStyle = pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.white);

    if (_entries.isEmpty) {
      return pw.Center(
        child: pw.Text(
          'No students enrolled for $_selectedYear.',
          style: const pw.TextStyle(fontSize: 14, color: PdfColors.grey600),
        ),
      );
    }

    final data = buildPdfTableRows(_entries);

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: data,
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      headerStyle: headerStyle,
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue800),
      cellStyle: const pw.TextStyle(fontSize: 9, color: PdfColors.black),
      cellPadding: cellPad,
      cellAlignments: {
        0: pw.Alignment.center,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.centerLeft,
        3: pw.Alignment.centerLeft,
        4: pw.Alignment.centerLeft,
        5: pw.Alignment.centerLeft,
      },
      oddRowDecoration: const pw.BoxDecoration(color: PdfColors.grey100),
      columnWidths: colWidths,
    );
  }

  /// Returns unique non-empty student classes joined by newlines, or `'-'` if none.
  static String formatUniqueClasses(List<BatchInfo> batches) {
    final seen = <String>{};
    final classes = <String>[];
    for (final b in batches) {
      final cls = b.studentClass?.trim();
      if (cls != null && cls.isNotEmpty && seen.add(cls.toLowerCase())) {
        classes.add(cls);
      }
    }
    return classes.isEmpty ? '-' : classes.join('\n');
  }

  /// Formats [entries] into rows for the Annual Report PDF table.
  static List<List<String>> buildPdfTableRows(List<AnnualReportEntry> entries) {
    return entries.asMap().entries.map((e) {
      final index = e.key;
      final entry = e.value;
      final classText = formatUniqueClasses(entry.batches);
      final batchText = entry.batches
          .map((b) => (b.batchName != null && b.batchName!.trim().isNotEmpty) ? b.batchName!.trim() : '-')
          .join('\n');
      final scheduleText = entry.batches.map((b) {
        final parts = [b.scheduleDays?.trim(), b.timeSlot?.trim()]
            .where((s) => s != null && s.isNotEmpty)
            .join(' ');
        return parts.isEmpty ? '-' : parts;
      }).join('\n');

      return ['${index + 1}', entry.studentName, entry.phone ?? '-', classText, batchText, scheduleText];
    }).toList();
  }
}

/// Accumulates deduplicated batch enrollments for one student.
class _StudentBatchAccumulator {
  final int studentId;
  final String studentName;
  final String? phone;
  final List<BatchInfo> _batches = [];
  final List<bool> _isActiveFlags = [];
  final Map<int, int> _batchIdToIndex = {};
  final Map<String, int> _snapshotKeyToIndex = {};

  _StudentBatchAccumulator({
    required this.studentId,
    required this.studentName,
    this.phone,
  });

  void addOrUpdateBatch(BatchInfo batch, {required bool isActive}) {
    final snapshotKey = _buildSnapshotKey(batch);
    int? existingIndex = batch.batchId != null ? _batchIdToIndex[batch.batchId!] : null;
    if (existingIndex == null && snapshotKey != null) {
      existingIndex = _snapshotKeyToIndex[snapshotKey];
    }

    if (existingIndex == null) {
      final newIndex = _batches.length;
      _batches.add(batch);
      _isActiveFlags.add(isActive);
      if (batch.batchId != null) _batchIdToIndex[batch.batchId!] = newIndex;
      if (snapshotKey != null) _snapshotKeyToIndex[snapshotKey] = newIndex;
      return;
    }

    // Prefer an active enrollment over a closed one; otherwise keep the latest.
    final existingIsActive = _isActiveFlags[existingIndex];
    if (isActive || !existingIsActive) {
      final existing = _batches[existingIndex];
      _batches[existingIndex] = BatchInfo(
        batchId: batch.batchId ?? existing.batchId,
        batchName: _nonEmptyOrFallback(batch.batchName, existing.batchName),
        studentClass: _nonEmptyOrFallback(batch.studentClass, existing.studentClass),
        scheduleDays: _nonEmptyOrFallback(batch.scheduleDays, existing.scheduleDays),
        timeSlot: _nonEmptyOrFallback(batch.timeSlot, existing.timeSlot),
      );
      _isActiveFlags[existingIndex] = isActive;
      if (batch.batchId != null) _batchIdToIndex[batch.batchId!] = existingIndex;
      if (snapshotKey != null) _snapshotKeyToIndex[snapshotKey] = existingIndex;
    }
  }

  AnnualReportEntry toEntry() {
    return AnnualReportEntry(
      studentId: studentId,
      studentName: studentName,
      phone: phone,
      batches: List.unmodifiable(_batches),
    );
  }

  static String? _buildSnapshotKey(BatchInfo batch) {
    final name = (batch.batchName ?? '').trim().toLowerCase();
    if (name.isEmpty) return null;
    final days = (batch.scheduleDays ?? '').trim().toLowerCase();
    final time = (batch.timeSlot ?? '').trim().toLowerCase();
    return '$name|$days|$time';
  }

  static String? _nonEmptyOrFallback(String? primary, String? fallback) {
    if (primary != null && primary.trim().isNotEmpty) return primary;
    return fallback;
  }
}
