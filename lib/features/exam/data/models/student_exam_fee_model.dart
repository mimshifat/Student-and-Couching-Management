import 'dart:convert';

import '../../../../core/utils/date_utils.dart';
import '../../domain/entities/student_exam_fee.dart';

class StudentExamFeeModel extends StudentExamFee {
  const StudentExamFeeModel({
    required super.examId,
    required super.batchId,
    required super.studentId,
    required super.examTitle,
    required super.examType,
    required super.examDate,
    required super.totalMarks,
    required super.examFee,
    super.batchSnapshot,
    super.batchName,
    super.resultId,
    super.obtainedMarks,
    super.isAbsent = false,
    super.hasPaid = false,
  });

  factory StudentExamFeeModel.fromMap(
    Map<String, dynamic> map, {
    required int studentId,
  }) {
    Map<String, dynamic>? snapshot;
    final raw = map['batch_snapshot'];
    if (raw is String && raw.isNotEmpty) {
      try {
        snapshot = jsonDecode(raw) as Map<String, dynamic>?;
      } catch (_) {
        // Ignore malformed JSON — displayBatchName falls back to liveBatchName
      }
    }

    String? finalBatchName =
        (map['live_batch_name'] ?? map['batch_name']) as String?;
    if (finalBatchName == null || finalBatchName.trim().isEmpty) {
      final snapshotName = snapshot?['name'] as String?;
      if (snapshotName != null && snapshotName.trim().isNotEmpty) {
        finalBatchName = snapshotName;
      }
    }

    return StudentExamFeeModel(
      examId: (map['exam_id'] as num).toInt(),
      batchId: (map['batch_id'] as num).toInt(),
      studentId: studentId,
      examTitle: (map['exam_title'] as String?) ?? '',
      examType: (map['exam_type'] as String?) ?? 'Monthly',
      examDate: DateUtilsHelper.parseFromDb(map['exam_date']),
      totalMarks: (map['total_marks'] as num).toDouble(),
      examFee: (map['exam_fee'] as num).toDouble(),
      batchSnapshot: snapshot,
      batchName: finalBatchName,
      resultId: (map['result_id'] as num?)?.toInt(),
      obtainedMarks: (map['obtained_marks'] as num?)?.toDouble(),
      isAbsent: (map['is_absent'] as num? ?? 0) == 1,
      hasPaid: (map['has_paid'] as num? ?? 0) == 1,
    );
  }
}
