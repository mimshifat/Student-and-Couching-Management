import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:student_management/features/fee/domain/entities/fee_record.dart';
import 'package:student_management/features/fee/domain/repositories/fee_repository.dart';
import 'package:student_management/features/fee/presentation/providers/fee_provider.dart';
import 'package:student_management/features/student/domain/entities/student.dart';
import 'package:student_management/features/student/domain/entities/student_summary.dart';
import 'package:student_management/features/student/domain/repositories/student_repository.dart';
import 'package:student_management/features/student/presentation/widgets/student_fee_history_widget.dart';

class _FakeFeeRepository implements FeeRepository {
  final List<FeeRecord> records;

  _FakeFeeRepository(this.records);

  @override
  Future<List<FeeRecord>> getFeeRecordsForStudent(int studentId) async =>
      records;

  @override
  Future<void> generateFeeRecords(int studentId, DateTime studentCreatedAt) async {}

  @override
  Future<void> addPaymentTransaction(
    int feeRecordId,
    double paymentAmount, {
    bool isSettled = false,
    String? note,
  }) async {}

  @override
  Future<List<Map<String, dynamic>>> getFeeCollectionReport(
      int month, int year) async =>
      [];

  @override
  Future<List<FeeRecord>> getPendingFeeRecords({
    int? year,
    bool includePreviousUnpaid = false,
  }) async =>
      [];
}

class _FakeStudentRepository implements StudentRepository {
  @override
  Future<Student?> getStudentById(int id) async => null;

  @override
  Future<int> deleteStudent(int id) async => 0;

  @override
  Future<List<int>> getActiveStudentIds() async => [];

  @override
  Future<List<Student>> getAllStudents() async => [];

  @override
  Future<List<String>> getDistinctClassNames() async => [];

  @override
  Future<List<StudentSummary>> getFilteredStudentSummaries({
    String? status,
    String? className,
    int? batchId,
    String? searchQuery,
  }) async =>
      [];

  @override
  Future<String?> getStudentPhoneById(int id) async => null;

  @override
  Future<List<Student>> getStudentsByBatch(int batchId) async => [];

  @override
  Future<List<Student>> getStudentsEverEnrolledInBatch(int batchId) async => [];

  @override
  Future<int> insertStudent(Student student) async => 1;

  @override
  Future<List<Student>> searchStudents(String query) async => [];

  @override
  Future<int> updateStudent(Student student) async => 1;
}

FeeRecord _makeRecord({
  required int id,
  required int month,
  required int year,
  required double totalAmount,
  double paidAmount = 0,
  bool isSettled = false,
  String batch = 'English (Everyday | 5:00 PM - 6:00 PM)',
}) {
  final now = DateTime(year, month, 1);
  return FeeRecord(
    id: id,
    studentId: 49,
    month: month,
    year: year,
    totalAmount: totalAmount,
    paidAmount: paidAmount,
    isSettled: isSettled,
    batchDetailsSnapshot: batch,
    studentName: 'Eka',
    createdAt: now,
    updatedAt: now,
  );
}

Widget _wrapWithProvider(FeeProvider provider) {
  return MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: const MediaQueryData(size: Size(360, 800)),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: ChangeNotifierProvider<FeeProvider>.value(
            value: provider,
            child: const StudentFeeHistoryWidget(studentId: 49),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('displays total due summary with multi-month & multi-batch breakdown',
      (tester) async {
    final records = [
      // 2026 due records across two batches (with one partial payment)
      _makeRecord(
        id: 1,
        month: 10,
        year: 2026,
        totalAmount: 200,
        paidAmount: 0,
        batch: 'English (Everyday | 5:00 PM - 6:00 PM)',
      ),
      _makeRecord(
        id: 2,
        month: 9,
        year: 2026,
        totalAmount: 200,
        paidAmount: 50,
        batch: 'English (Everyday | 5:00 PM - 6:00 PM)',
      ),
      _makeRecord(
        id: 3,
        month: 10,
        year: 2026,
        totalAmount: 450,
        paidAmount: 0,
        batch: 'Class 7: Math &Science (Everyday | 4:00 PM - 5:00 PM)',
      ),
      // 2025 due record
      _makeRecord(
        id: 4,
        month: 12,
        year: 2025,
        totalAmount: 450,
        paidAmount: 0,
        batch: 'Class 7: Math &Science (Everyday | 4:00 PM - 5:00 PM)',
      ),
      // Settled / paid records (should NOT count toward due)
      _makeRecord(
        id: 5,
        month: 8,
        year: 2026,
        totalAmount: 200,
        paidAmount: 200,
        batch: 'English (Everyday | 5:00 PM - 6:00 PM)',
      ),
      _makeRecord(
        id: 6,
        month: 7,
        year: 2026,
        totalAmount: 200,
        paidAmount: 100,
        isSettled: true,
        batch: 'English (Everyday | 5:00 PM - 6:00 PM)',
      ),
    ];

    final provider = FeeProvider(
      _FakeFeeRepository(records),
      _FakeStudentRepository(),
    );

    await tester.pumpWidget(_wrapWithProvider(provider));
    await tester.pumpAndSettle();

    // Overall due = 200 + 150 + 450 + 450 = 1,250
    expect(find.text('Total Due (All Years)'), findsOneWidget);
    expect(find.text('৳ 1,250'), findsOneWidget);
    // Unique due months: Dec 2025, Sep 2026, Oct 2026 -> 3 Months
    expect(find.text('3 Months'), findsOneWidget);
    expect(find.text('Dec 2025 – Oct 2026'), findsOneWidget);
    expect(find.text('4'), findsOneWidget); // 4 unpaid bills
    expect(find.text('Partial Paid'), findsOneWidget);
    expect(find.text('৳ 50'), findsOneWidget);

    // Multi-batch breakdown
    expect(find.text('By Batch'), findsOneWidget);
    expect(find.text('Class 7: Math &Science (2 mo)'), findsOneWidget);
    expect(find.text('৳ 900'), findsOneWidget);
    expect(find.text('English (2 mo)'), findsOneWidget);
    expect(find.text('৳ 350'), findsOneWidget);

    // Tab counts
    expect(find.text('Due (4)'), findsOneWidget);
    expect(find.text('Paid (2)'), findsOneWidget);

    // Filter to 2026 -> 2026 due = 200 + 150 + 450 = 800, plus All years notice
    await tester.tap(find.text('All Years'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2026').last);
    await tester.pumpAndSettle();

    expect(find.text('Total Due (2026)'), findsOneWidget);
    expect(find.text('৳ 800'), findsOneWidget);
    expect(find.text('All years total due: ৳ 1,250'), findsOneWidget);

    // Tap "Show All" to clear year filter
    await tester.tap(find.text('Show All'));
    await tester.pumpAndSettle();
    expect(find.text('Total Due (All Years)'), findsOneWidget);
    expect(find.text('৳ 1,250'), findsOneWidget);

    // Switch to Paid tab
    await tester.tap(find.text('Paid (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Total Paid (All Years)'), findsOneWidget);
    expect(find.text('৳ 300'), findsOneWidget);
  });

  testWidgets('displays all clear card when student has zero dues',
      (tester) async {
    final records = [
      _makeRecord(
        id: 1,
        month: 10,
        year: 2026,
        totalAmount: 300,
        paidAmount: 300,
      ),
    ];

    final provider = FeeProvider(
      _FakeFeeRepository(records),
      _FakeStudentRepository(),
    );

    await tester.pumpWidget(_wrapWithProvider(provider));
    await tester.pumpAndSettle();

    expect(find.text('৳ 0'), findsOneWidget);
    expect(find.text('All Clear'), findsOneWidget);
    expect(find.text('Due (0)'), findsOneWidget);
    expect(find.text('Paid (1)'), findsOneWidget);
  });
}
