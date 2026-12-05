import '../entities/exam.dart';
import '../entities/result.dart';
import '../entities/detailed_result.dart';
import '../entities/batch_summary.dart';
import '../entities/student_exam_fee.dart';

abstract class ExamRepository {
  Future<int> insertExam(Exam exam);
  Future<int> updateExam(Exam exam);
  Future<int> deleteExam(int id);
  Future<List<Exam>> getExamsByBatch(int batchId);
  Future<List<Exam>> getAllExams();
  Future<List<Exam>> getFilteredExams({int? year, int? startMonth, int? endMonth, int? batchId, String? searchQuery});
  
  Future<void> saveResults(int examId, List<ExamResult> results);
  Future<List<ExamResult>> getResultsForExam(int examId);
  Future<List<ExamResult>> getResultsForStudent(int studentId);
  Future<List<ExamResult>> getResultsForStudentAndBatch(int studentId, int batchId);
  
  Future<List<DetailedResult>> getDetailedResultsForStudent(int studentId);
  Future<List<DetailedResult>> getDetailedResultsByBatch(int? batchId, {int? year, int? startMonth, int? endMonth});

  // --- Performance-optimised queries (year/month filtered at DB level) ---
  /// Returns detailed results for a student filtered by time in SQL (no in-memory loop).
  Future<List<DetailedResult>> getDetailedResultsForStudentFiltered(int studentId, {int? year, int? startMonth, int? endMonth});

  /// Returns one aggregate row per batch — avoids loading thousands of raw rows.
  Future<List<BatchSummary>> getBatchSummaries(int? batchId, {int? year, int? startMonth, int? endMonth});

  /// Returns all exams with exam_fee > 0 applicable to [studentId], with payment status.
  Future<List<StudentExamFee>> getExamFeesForStudent(int studentId);

  /// Updates or inserts the payment status (`has_paid`) for a single student exam,
  /// returning the affected `results.id`.
  Future<int> setExamFeePaid({
    required int examId,
    required int studentId,
    required int batchId,
    required bool hasPaid,
  });
}
