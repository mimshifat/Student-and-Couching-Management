import 'exam.dart';

class StudentExamFee {
  final int examId;
  final int batchId;
  final int studentId;
  final String examTitle;
  final String examType;
  final DateTime examDate;
  final double totalMarks;
  final double examFee;
  final Map<String, dynamic>? batchSnapshot;
  final String? batchName;
  final int? resultId;
  final double? obtainedMarks;
  final bool isAbsent;
  final bool hasPaid;

  const StudentExamFee({
    required this.examId,
    required this.batchId,
    required this.studentId,
    required this.examTitle,
    required this.examType,
    required this.examDate,
    required this.totalMarks,
    required this.examFee,
    this.batchSnapshot,
    this.batchName,
    this.resultId,
    this.obtainedMarks,
    this.isAbsent = false,
    this.hasPaid = false,
  });

  String get displayBatchName {
    final snapshotName = batchSnapshot?['name'] as String?;
    if (snapshotName != null && snapshotName.trim().isNotEmpty) {
      return snapshotName.trim();
    }
    if (batchName != null && batchName!.trim().isNotEmpty) {
      return batchName!.trim();
    }
    return 'Unknown Batch';
  }

  Exam toExam() => Exam(
        id: examId,
        batchId: batchId,
        title: examTitle,
        examType: examType,
        examDate: examDate,
        totalMarks: totalMarks,
        examFee: examFee,
        createdAt: examDate,
        batchName: displayBatchName,
        batchSnapshot: batchSnapshot,
      );

  StudentExamFee copyWith({
    int? resultId,
    double? obtainedMarks,
    bool? isAbsent,
    bool? hasPaid,
  }) {
    return StudentExamFee(
      examId: examId,
      batchId: batchId,
      studentId: studentId,
      examTitle: examTitle,
      examType: examType,
      examDate: examDate,
      totalMarks: totalMarks,
      examFee: examFee,
      batchSnapshot: batchSnapshot,
      batchName: batchName,
      resultId: resultId ?? this.resultId,
      obtainedMarks: obtainedMarks ?? this.obtainedMarks,
      isAbsent: isAbsent ?? this.isAbsent,
      hasPaid: hasPaid ?? this.hasPaid,
    );
  }
}
