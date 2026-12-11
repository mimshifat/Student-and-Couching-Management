import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:student_management/features/enrollment/domain/entities/enrollment.dart';
import 'package:student_management/features/enrollment/domain/repositories/enrollment_repository.dart';
import 'package:student_management/features/exam/domain/entities/batch_summary.dart';
import 'package:student_management/features/exam/domain/entities/detailed_result.dart';
import 'package:student_management/features/exam/domain/entities/exam.dart';
import 'package:student_management/features/exam/domain/entities/result.dart';
import 'package:student_management/features/exam/data/models/student_exam_fee_model.dart';
import 'package:student_management/features/exam/domain/entities/student_exam_fee.dart';
import 'package:student_management/features/exam/domain/repositories/exam_repository.dart';
import 'package:student_management/features/exam/presentation/providers/exam_provider.dart';
import 'package:student_management/features/exam/presentation/screens/result_entry_screen.dart';
import 'package:student_management/features/student/presentation/widgets/student_exam_fee_widget.dart';

class _FakeExamRepository implements ExamRepository {
  final List<StudentExamFee> examFees;
  final List<({int examId, int studentId, int batchId, bool hasPaid})>
      paidUpdates = [];

  _FakeExamRepository(this.examFees);

  @override
  Future<List<StudentExamFee>> getExamFeesForStudent(int studentId) async =>
      examFees;

  @override
  Future<int> setExamFeePaid({
    required int examId,
    required int studentId,
    required int batchId,
    required bool hasPaid,
  }) async {
    paidUpdates.add((
      examId: examId,
      studentId: studentId,
      batchId: batchId,
      hasPaid: hasPaid,
    ));
    return 1;
  }

  @override
  Future<int> deleteExam(int id) async => 1;

  @override
  Future<List<Exam>> getAllExams() async => [];

  @override
  Future<List<BatchSummary>> getBatchSummaries(
    int? batchId, {
    int? year,
    int? startMonth,
    int? endMonth,
  }) async =>
      [];

  @override
  Future<List<DetailedResult>> getDetailedResultsByBatch(
    int? batchId, {
    int? year,
    int? startMonth,
    int? endMonth,
  }) async =>
      [];

  @override
  Future<List<DetailedResult>> getDetailedResultsForStudent(
          int studentId) async =>
      [];

  @override
  Future<List<DetailedResult>> getDetailedResultsForStudentFiltered(
    int studentId, {
    int? year,
    int? startMonth,
    int? endMonth,
  }) async =>
      [];

  @override
  Future<List<Exam>> getExamsByBatch(int batchId) async => [];

  @override
  Future<List<Exam>> getFilteredExams({
    int? year,
    int? startMonth,
    int? endMonth,
    int? batchId,
    String? searchQuery,
  }) async =>
      [];

  @override
  Future<List<ExamResult>> getResultsForExam(int examId) async => [
        ExamResult(
          id: 501,
          examId: examId,
          studentId: 49,
          batchId: 1,
          obtainedMarks: 42,
          hasPaid: examFees.firstWhere((e) => e.examId == examId).hasPaid,
          createdAt: DateTime(2026, 10, 12),
          studentName: 'Eka',
        ),
      ];

  @override
  Future<List<ExamResult>> getResultsForStudent(int studentId) async => [];

  @override
  Future<List<ExamResult>> getResultsForStudentAndBatch(
          int studentId, int batchId) async =>
      [];

  @override
  Future<int> insertExam(Exam exam) async => 1;

  @override
  Future<void> saveResults(int examId, List<ExamResult> results) async {}

  @override
  Future<int> updateExam(Exam exam) async => 1;
}

class _FakeEnrollmentRepository implements EnrollmentRepository {
  @override
  Future<int> deactivateEnrollment(int id, DateTime leaveDate) async => 1;

  @override
  Future<int> enrollStudent(Enrollment enrollment) async => 1;

  @override
  Future<List<Enrollment>> getActiveEnrollments(int studentId) async => [];

  @override
  Future<List<Enrollment>> getAllEnrollments() async => [];

  @override
  Future<List<int>> getDistinctEnrollmentYears() async => [];

  @override
  Future<List<Enrollment>> getEnrollmentHistory(int studentId) async => [];

  @override
  Future<List<Map<String, dynamic>>> getEnrollmentsByYear(int year) async => [];

  @override
  Future<List<Enrollment>> getStudentsByBatch(int batchId) async => [];

  @override
  Future<List<Enrollment>> getStudentsEnrolledOnDate(
          int batchId, DateTime date) async =>
      [];

  @override
  Future<bool> isStudentActive(int studentId) async => true;

  @override
  Future<int> updateFeeOverride(int id, double? feeOverride) async => 1;
}

Widget _wrapWithProvider(ExamProvider provider) {
  return ChangeNotifierProvider<ExamProvider>.value(
    value: provider,
    child: const MaterialApp(
      home: Scaffold(
        body: MediaQuery(
          data: MediaQueryData(size: Size(360, 800)),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: StudentExamFeeWidget(studentId: 49),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
      'shows exam fee summary, filters, year switcher, and toggles paid status',
      (tester) async {
    final examFees = [
      StudentExamFee(
        examId: 10,
        batchId: 1,
        studentId: 49,
        examTitle: 'Mid Term Exam',
        examType: 'Term',
        examDate: DateTime(2026, 10, 12),
        totalMarks: 50,
        examFee: 150,
        batchName: 'English',
        obtainedMarks: 42,
        hasPaid: false,
      ),
      StudentExamFee(
        examId: 11,
        batchId: 2,
        studentId: 49,
        examTitle: 'Chapter 4 Quiz',
        examType: 'Weekly',
        examDate: DateTime(2026, 9, 5),
        totalMarks: 25,
        examFee: 100,
        batchName: 'Class 7: Math &Science',
        hasPaid: true,
      ),
      StudentExamFee(
        examId: 12,
        batchId: 1,
        studentId: 49,
        examTitle: 'Annual Exam',
        examType: 'Annual',
        examDate: DateTime(2025, 12, 1),
        totalMarks: 100,
        examFee: 200,
        batchName: 'English',
        isAbsent: true,
        hasPaid: false,
      ),
    ];

    final repo = _FakeExamRepository(examFees);
    final provider = ExamProvider(repo, _FakeEnrollmentRepository());

    await tester.pumpWidget(_wrapWithProvider(provider));
    await tester.pumpAndSettle();

    // Summary totals: Due = 350, 1 / 3 Paid
    expect(find.text('Exam Fee Due (All Years)'), findsOneWidget);
    expect(find.text('1 / 3 Paid'), findsOneWidget);
    expect(find.text('৳ 350'), findsOneWidget);

    // Filter pill counts (default Due tab selected)
    expect(find.text('Due (2)'), findsOneWidget);
    expect(find.text('Paid (1)'), findsOneWidget);
    expect(find.textContaining('Mid Term Exam'), findsOneWidget);
    expect(find.textContaining('Annual Exam'), findsOneWidget);
    expect(find.textContaining('Chapter 4 Quiz'), findsNothing);

    // Mark "Mid Term Exam" as Paid
    await tester.tap(find.text('Mark Paid').first);
    await tester.pumpAndSettle();

    expect(repo.paidUpdates.length, 1);
    expect(repo.paidUpdates.first.examId, 10);
    expect(repo.paidUpdates.first.hasPaid, true);

    // Updated summary: 2 / 3 Paid, Due = 200
    expect(find.text('2 / 3 Paid'), findsOneWidget);
    expect(find.text('৳ 200'), findsOneWidget);
    expect(find.text('Due (1)'), findsOneWidget);
    expect(find.text('Paid (2)'), findsOneWidget);

    // Switch to Paid (2) -> summary shows Exam Fee Paid = 250 (not Due)
    await tester.tap(find.text('Paid (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Exam Fee Paid (All Years)'), findsOneWidget);
    expect(find.text('৳ 250'), findsOneWidget);
    expect(find.text('Exam Fee Due (All Years)'), findsNothing);

    // Switch back to Due (1) and filter by year 2026 (2026 due = 0, but 2025 has 200 due)
    await tester.tap(find.text('Due (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All Years'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026').last);
    await tester.pumpAndSettle();

    expect(find.text('Exam Fee Due (2026)'), findsOneWidget);
    expect(find.text('2 / 2 Paid'), findsOneWidget);
    expect(find.text('All years exam fee due: ৳ 200'), findsOneWidget);

    // Tap Show All
    await tester.tap(find.text('Show All'));
    await tester.pumpAndSettle();
    expect(find.text('Exam Fee Due (All Years)'), findsOneWidget);
  });

  testWidgets('shows empty state when student has no exam fees',
      (tester) async {
    final repo = _FakeExamRepository([]);
    final provider = ExamProvider(repo, _FakeEnrollmentRepository());

    await tester.pumpWidget(_wrapWithProvider(provider));
    await tester.pumpAndSettle();

    expect(find.text('No exam fees found'), findsOneWidget);
  });

  testWidgets(
      'bidirectional sync and clicking exam title opens ResultEntryScreen',
      (tester) async {
    final examFees = [
      StudentExamFee(
        examId: 10,
        batchId: 1,
        studentId: 49,
        examTitle: 'Mid Term Exam',
        examType: 'Term',
        examDate: DateTime(2026, 10, 12),
        totalMarks: 50,
        examFee: 150,
        batchName: 'English',
        obtainedMarks: 42,
        hasPaid: false,
      ),
    ];

    final repo = _FakeExamRepository(examFees);
    final provider = ExamProvider(repo, _FakeEnrollmentRepository());

    // Simulate exam results already loaded in ExamProvider
    await provider.prepareResultsForExam(examFees.first.toExam());
    expect(provider.currentResults.first.hasPaid, false);

    await tester.pumpWidget(_wrapWithProvider(provider));
    await tester.pumpAndSettle();

    // 1. Toggle paid in StudentExamFeeWidget -> currentResults updates instantly
    await tester.tap(find.text('Mark Paid'));
    await tester.pumpAndSettle();
    expect(provider.currentResults.first.hasPaid, true);

    // 2. Simulate external exam update + saveResults -> StudentExamFeeWidget updates instantly
    examFees[0] = examFees[0].copyWith(hasPaid: false);
    await provider.saveResults(10);
    await tester.pumpAndSettle();
    expect(find.text('Due: ৳150'), findsOneWidget);
    expect(find.text('0 / 1 Paid'), findsOneWidget);

    // 3. Click exam title -> opens ResultEntryScreen for that exam
    await tester.tap(find.textContaining('Mid Term Exam').first);
    await tester.pumpAndSettle();
    expect(find.byType(ResultEntryScreen), findsOneWidget);
    expect(find.text('Result Entry'), findsOneWidget);
    expect(find.text('Mid Term Exam'), findsOneWidget);
  });

  testWidgets('toggling paid works when repository returns List<StudentExamFeeModel>',
      (tester) async {
    final modelList = <StudentExamFeeModel>[
      StudentExamFeeModel(
        examId: 20,
        batchId: 1,
        studentId: 49,
        examTitle: 'Model Covariance Test',
        examType: 'Test',
        examDate: DateTime(2026, 10, 20),
        totalMarks: 50,
        examFee: 250,
        batchName: 'English',
        hasPaid: false,
      ),
    ];

    final repo = _FakeExamRepository(modelList);
    final provider = ExamProvider(repo, _FakeEnrollmentRepository());

    await tester.pumpWidget(_wrapWithProvider(provider));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mark Paid'));
    await tester.pumpAndSettle();

    expect(provider.studentExamFeesError, isNull);
    expect(find.text('1 / 1 Paid'), findsOneWidget);
    expect(find.text('Due (0)'), findsOneWidget);
    expect(find.text('Paid (1)'), findsOneWidget);

    await tester.tap(find.text('Paid (1)'));
    await tester.pumpAndSettle();
    expect(find.text('Mark Unpaid'), findsOneWidget);
  });
}
