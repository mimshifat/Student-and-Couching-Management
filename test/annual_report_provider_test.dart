import 'package:flutter_test/flutter_test.dart';
import 'package:student_management/features/enrollment/domain/entities/annual_report_entry.dart';
import 'package:student_management/features/enrollment/domain/entities/enrollment.dart';
import 'package:student_management/features/enrollment/domain/repositories/enrollment_repository.dart';
import 'package:student_management/features/enrollment/presentation/providers/annual_report_provider.dart';

class _FakeEnrollmentRepository implements EnrollmentRepository {
  final List<Map<String, dynamic>> rows;

  _FakeEnrollmentRepository({
    required this.rows,
  });

  @override
  Future<List<Map<String, dynamic>>> getEnrollmentsByYear(int year) async => rows;

  @override
  Future<List<int>> getDistinctEnrollmentYears() async => const [2026];

  @override
  Future<int> deactivateEnrollment(int id, DateTime leaveDate) async => 1;

  @override
  Future<int> enrollStudent(Enrollment enrollment) async => 1;

  @override
  Future<List<Enrollment>> getActiveEnrollments(int studentId) async => [];

  @override
  Future<List<Enrollment>> getAllEnrollments() async => [];

  @override
  Future<List<Enrollment>> getEnrollmentHistory(int studentId) async => [];

  @override
  Future<List<Enrollment>> getStudentsByBatch(int batchId) async => [];

  @override
  Future<List<Enrollment>> getStudentsEnrolledOnDate(int batchId, DateTime date) async => [];

  @override
  Future<bool> isStudentActive(int studentId) async => true;

  @override
  Future<int> updateFeeOverride(int id, double? feeOverride) async => 1;
}

void main() {
  group('AnnualReportProvider', () {
    test('deduplicates same class when student is enrolled in multiple batches', () async {
      final repo = _FakeEnrollmentRepository(rows: [
        {
          'student_id': 5,
          'batch_id': 1,
          'leave_date': null,
          'student_name': 'Ahmed',
          'phone': '01625633730',
          'student_class': 'Class 8',
          'batch_name_snapshot': 'Class 8: Math & Science',
          'schedule_days': 'Everyday',
          'time_slot': '7:00 AM - 8:00 AM',
        },
        {
          'student_id': 5,
          'batch_id': 2,
          'leave_date': null,
          'student_name': 'Ahmed',
          'phone': '01625633730',
          'student_class': 'Class 8',
          'batch_name_snapshot': 'English',
          'schedule_days': 'Everyday',
          'time_slot': '5:00 PM - 6:00 PM',
        },
      ]);

      final provider = AnnualReportProvider(repo);
      await provider.loadReport(2026);

      expect(provider.entries.length, 1);
      expect(provider.entries.first.batches.length, 2);

      final pdfRows = AnnualReportProvider.buildPdfTableRows(provider.entries);
      expect(pdfRows.length, 1);
      expect(pdfRows.first[1], 'Ahmed');
      expect(pdfRows.first[3], 'Class 8');
      expect(pdfRows.first[4], 'Class 8: Math & Science\nEnglish');
      expect(pdfRows.first[5], 'Everyday 7:00 AM - 8:00 AM\nEveryday 5:00 PM - 6:00 PM');
    });

    test('deduplicates closed and re-enrolled same batch (single and multi-batch)', () async {
      final repo = _FakeEnrollmentRepository(rows: [
        // Asha: enrolled -> closed -> re-enrolled in same batch
        {
          'student_id': 7,
          'batch_id': 10,
          'leave_date': '2026-03-01',
          'student_name': 'Asha',
          'phone': '01733883045',
          'student_class': 'Class 6',
          'batch_name_snapshot': 'Class 6: Math & English',
          'schedule_days': 'Everyday',
          'time_slot': '3:00 PM - 4:00 PM',
        },
        {
          'student_id': 7,
          'batch_id': 10,
          'leave_date': null,
          'student_name': 'Asha',
          'phone': '01733883045',
          'student_class': 'Class 6',
          'batch_name_snapshot': 'Class 6: Math & English',
          'schedule_days': 'Everyday',
          'time_slot': '3:00 PM - 4:00 PM',
        },
        // Fariha: batch 20 (closed), batch 21 (active), batch 20 (re-enrolled active)
        {
          'student_id': 12,
          'batch_id': 20,
          'leave_date': '2026-02-15',
          'student_name': 'Fariha',
          'phone': '01731780774',
          'student_class': 'Class 7',
          'batch_name_snapshot': 'Class 7: Math &Science',
          'schedule_days': 'Everyday',
          'time_slot': '4:00 PM - 5:00 PM',
        },
        {
          'student_id': 12,
          'batch_id': 21,
          'leave_date': null,
          'student_name': 'Fariha',
          'phone': '01731780774',
          'student_class': 'Class 7',
          'batch_name_snapshot': 'English',
          'schedule_days': 'Everyday',
          'time_slot': '5:00 PM - 6:00 PM',
        },
        {
          'student_id': 12,
          'batch_id': 20,
          'leave_date': null,
          'student_name': 'Fariha',
          'phone': '01731780774',
          'student_class': 'Class 7',
          'batch_name_snapshot': 'Class 7: Math &Science',
          'schedule_days': 'Everyday',
          'time_slot': '4:00 PM - 5:00 PM',
        },
      ]);

      final provider = AnnualReportProvider(repo);
      await provider.loadReport(2026);

      expect(provider.entries.length, 2);
      expect(provider.entries[0].batches.length, 1);
      expect(provider.entries[1].batches.length, 2);

      final pdfRows = AnnualReportProvider.buildPdfTableRows(provider.entries);
      // Asha
      expect(pdfRows[0][1], 'Asha');
      expect(pdfRows[0][3], 'Class 6');
      expect(pdfRows[0][4], 'Class 6: Math & English');
      expect(pdfRows[0][5], 'Everyday 3:00 PM - 4:00 PM');

      // Fariha
      expect(pdfRows[1][1], 'Fariha');
      expect(pdfRows[1][3], 'Class 7');
      expect(pdfRows[1][4], 'Class 7: Math &Science\nEnglish');
      expect(pdfRows[1][5], 'Everyday 4:00 PM - 5:00 PM\nEveryday 5:00 PM - 6:00 PM');
    });

    test('prefers active re-enrollment snapshot when batch schedule or class updated', () async {
      final repo = _FakeEnrollmentRepository(rows: [
        {
          'student_id': 1,
          'batch_id': 99,
          'leave_date': '2026-04-01',
          'student_name': 'Karim',
          'phone': '01700000000',
          'student_class': 'Class 8',
          'batch_name_snapshot': 'Science Batch',
          'schedule_days': 'Sat-Mon',
          'time_slot': '3:00 PM - 4:00 PM',
        },
        {
          'student_id': 1,
          'batch_id': 99,
          'leave_date': null,
          'student_name': 'Karim',
          'phone': '01700000000',
          'student_class': 'Class 8',
          'batch_name_snapshot': 'Science Batch',
          'schedule_days': 'Sun-Tue',
          'time_slot': '4:00 PM - 5:00 PM',
        },
      ]);

      final provider = AnnualReportProvider(repo);
      await provider.loadReport(2026);

      expect(provider.entries.first.batches.length, 1);
      final pdfRows = AnnualReportProvider.buildPdfTableRows(provider.entries);
      expect(pdfRows.first[4], 'Science Batch');
      expect(pdfRows.first[5], 'Sun-Tue 4:00 PM - 5:00 PM');
    });

    test('keeps distinct classes when student enrolled under different classes', () {
      const batches = [
        BatchInfo(batchName: 'Batch A', studentClass: 'Class 7'),
        BatchInfo(batchName: 'Batch B', studentClass: 'class 7 '),
        BatchInfo(batchName: 'Batch C', studentClass: 'Class 8'),
        BatchInfo(batchName: 'Batch D', studentClass: null),
      ];

      expect(AnnualReportProvider.formatUniqueClasses(batches), 'Class 7\nClass 8');
      expect(
        AnnualReportProvider.formatUniqueClasses(const [
          BatchInfo(batchName: 'Batch X', studentClass: ''),
          BatchInfo(batchName: 'Batch Y', studentClass: null),
        ]),
        '-',
      );
    });
  });
}
