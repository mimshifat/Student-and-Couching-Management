import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/number_format_extension.dart';
import '../../../exam/domain/entities/student_exam_fee.dart';
import '../../../exam/presentation/providers/exam_provider.dart';
import '../../../exam/presentation/screens/result_entry_screen.dart';

class StudentExamFeeWidget extends StatefulWidget {
  final int studentId;

  const StudentExamFeeWidget({super.key, required this.studentId});

  @override
  State<StudentExamFeeWidget> createState() => _StudentExamFeeWidgetState();
}

class _StudentExamFeeWidgetState extends State<StudentExamFeeWidget> {
  static final NumberFormat _currencyFormatter = NumberFormat('#,##0.##');

  static const Color _navy = Color(0xFF191A4E);
  static const Color _dueColor = Color(0xFFC62828);
  static const Color _dueBgColor = Color(0xFFFFEBEE);
  static const Color _dueBorderColor = Color(0xFFFFCDD2);

  static const Color _paidColor = Color(0xFF2B9348);
  static const Color _paidBgColor = Color(0xFFE8F8EE);
  static const Color _paidBorderColor = Color(0xFFC8E6C9);

  int? _selectedYear;
  int _selectedFilter = 0; // 0 = Due, 1 = Paid
  final Set<int> _updatingExamIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ExamProvider>().loadStudentExamFees(widget.studentId);
    });
  }

  String _formatAmount(double amount) => _currencyFormatter.format(amount);

  Widget _buildFilterButton(String label, int index) {
    final isSelected = _selectedFilter == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedFilter = index),
        child: Container(
          height: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(7),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withAlpha(15),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    )
                  ]
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.black87 : Colors.black54,
                fontSize: 12.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar({
    required List<int> availableYears,
    required int dueCount,
    required int paidCount,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Container(
            height: 38,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(9),
            ),
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                _buildFilterButton('Due ($dueCount)', 0),
                _buildFilterButton('Paid ($paidCount)', 1),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 38,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int?>(
              value: _selectedYear,
              hint: const Text(
                'All Years',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
              menuMaxHeight: 300,
              icon: const Icon(
                Icons.keyboard_arrow_down,
                size: 18,
                color: Colors.black54,
              ),
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('All Years'),
                ),
                ...availableYears.map(
                  (year) => DropdownMenuItem<int?>(
                    value: year,
                    child: Text(year.toString()),
                  ),
                ),
              ],
              onChanged: (val) => setState(() => _selectedYear = val),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required List<StudentExamFee> yearItems,
    required double overallTotalDue,
  }) {
    final paidItems = yearItems.where((e) => e.hasPaid).toList();
    final unpaidItems = yearItems.where((e) => !e.hasPaid).toList();

    final double totalPaid =
        paidItems.fold(0.0, (sum, e) => sum + e.examFee);
    final double totalDue =
        unpaidItems.fold(0.0, (sum, e) => sum + e.examFee);

    final bool isPaidTab = _selectedFilter == 1;
    final bool useGreenStyle = isPaidTab || unpaidItems.isEmpty;
    final Color accentColor = useGreenStyle ? _paidColor : _dueColor;
    final Color bgColor = useGreenStyle ? _paidBgColor : _dueBgColor;
    final Color borderColor =
        useGreenStyle ? _paidBorderColor : _dueBorderColor;
    final bool hasOtherYearDue =
        !isPaidTab && _selectedYear != null && overallTotalDue > totalDue + 0.01;

    final String titleText;
    if (isPaidTab) {
      titleText = _selectedYear == null
          ? 'Exam Fee Paid (All Years)'
          : 'Exam Fee Paid ($_selectedYear)';
    } else {
      titleText = _selectedYear == null
          ? 'Exam Fee Due (All Years)'
          : 'Exam Fee Due ($_selectedYear)';
    }
    final double displayAmount = isPaidTab ? totalPaid : totalDue;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: useGreenStyle
            ? null
            : const LinearGradient(
                colors: [Color(0xFFFFF8F8), Color(0xFFFFF1F2)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        color: useGreenStyle ? _paidBgColor.withValues(alpha: 0.7) : null,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: useGreenStyle
            ? null
            : [
                BoxShadow(
                  color: _dueColor.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                ),
                child: Icon(
                  isPaidTab
                      ? Icons.verified_outlined
                      : unpaidItems.isEmpty
                          ? Icons.check_circle_outline_rounded
                          : Icons.quiz_outlined,
                  color: accentColor,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titleText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '৳ ${_formatAmount(displayAmount)}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: accentColor,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  '${paidItems.length} / ${yearItems.length} Paid',
                  style: TextStyle(
                    color: accentColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
              ),
            ],
          ),
          if (hasOtherYearDue) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline,
                      size: 15, color: Colors.amber.shade900),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'All years exam fee due: ৳ ${_formatAmount(overallTotalDue)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => setState(() => _selectedYear = null),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 2),
                      child: Text(
                        'Show All',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber.shade900,
                          decoration: TextDecoration.underline,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _handleTogglePaid(StudentExamFee item) async {
    if (_updatingExamIds.contains(item.examId)) return;
    final provider = context.read<ExamProvider>();
    final messenger = ScaffoldMessenger.of(context);

    setState(() => _updatingExamIds.add(item.examId));
    try {
      final success = await provider.toggleStudentExamFeePaid(item);
      if (!mounted) return;
      if (success) {
        messenger
          ..clearSnackBars()
          ..showSnackBar(
            SnackBar(
              content: Text(
                item.hasPaid
                    ? 'Marked "${item.examTitle}" as unpaid.'
                    : 'Marked "${item.examTitle}" as paid.',
              ),
              backgroundColor: item.hasPaid ? Colors.orange : _paidColor,
              duration: const Duration(seconds: 2),
            ),
          );
      } else {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not update exam fee status.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _updatingExamIds.remove(item.examId));
      }
    }
  }

  Future<void> _openExamDetails(StudentExamFee item) async {
    final provider = context.read<ExamProvider>();
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ResultEntryScreen(exam: item.toExam()),
      ),
    );
    if (mounted) {
      await provider.refreshStudentExamFees(widget.studentId);
    }
  }

  Widget _buildExamFeeTile(StudentExamFee item) {
    final bool isUpdating = _updatingExamIds.contains(item.examId);
    final String dateStr = DateFormat('dd MMM yyyy').format(item.examDate);
    String resultPart = '';
    if (item.isAbsent) {
      resultPart = ' • Absent';
    } else if (item.obtainedMarks != null) {
      resultPart =
          ' • Marks: ${item.obtainedMarks!.toCleanString()}/${item.totalMarks.toCleanString()}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(9),
            onTap: () => _openExamDetails(item),
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFE8EAFA),
                borderRadius: BorderRadius.circular(9),
              ),
              child: const Icon(
                Icons.assignment_outlined,
                color: _navy,
                size: 18,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: InkWell(
              borderRadius: BorderRadius.circular(6),
              onTap: () => _openExamDetails(item),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text.rich(
                    TextSpan(
                      text: item.examTitle,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        height: 1.25,
                        color: _navy,
                      ),
                      children: const [
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: Padding(
                            padding: EdgeInsets.only(left: 2),
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 16,
                              color: Colors.black38,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${item.displayBatchName} • ${item.examType}',
                    style: TextStyle(
                      color: Colors.black87.withValues(alpha: 0.72),
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$dateStr$resultPart',
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: item.hasPaid ? _paidBgColor : _dueBgColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  item.hasPaid
                      ? 'Paid • ৳${_formatAmount(item.examFee)}'
                      : 'Due: ৳${_formatAmount(item.examFee)}',
                  style: TextStyle(
                    color: item.hasPaid ? _paidColor : _dueColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              InkWell(
                borderRadius: BorderRadius.circular(6),
                onTap: isUpdating ? null : () => _handleTogglePaid(item),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: item.hasPaid
                        ? Colors.grey.shade100
                        : const Color(0xFFE3F2FD),
                    borderRadius: BorderRadius.circular(6),
                    border: item.hasPaid
                        ? Border.all(color: Colors.grey.shade300)
                        : null,
                  ),
                  child: isUpdating
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.hasPaid
                                  ? Icons.undo
                                  : Icons.check_circle_outline,
                              size: 13,
                              color:
                                  item.hasPaid ? Colors.black54 : Colors.blue,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.hasPaid ? 'Mark Unpaid' : 'Mark Paid',
                              style: TextStyle(
                                color:
                                    item.hasPaid ? Colors.black54 : Colors.blue,
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ExamProvider>(
      builder: (context, provider, _) {
        if (provider.isStudentExamFeesLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        if (provider.studentExamFeesError != null) {
          return Center(
            child: Text('Error: ${provider.studentExamFeesError}'),
          );
        }

        final allItems = provider.studentExamFees;
        if (allItems.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                Icon(Icons.quiz_outlined, size: 52, color: Colors.grey.shade300),
                const SizedBox(height: 12),
                const Text(
                  'No exam fees found',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Exams with an exam fee for this student\'s batches will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: Colors.black38),
                ),
              ],
            ),
          );
        }

        final availableYears =
            allItems.map((e) => e.examDate.year).toSet().toList()
              ..sort((a, b) => b.compareTo(a));

        final yearItems = _selectedYear == null
            ? allItems
            : allItems
                .where((e) => e.examDate.year == _selectedYear)
                .toList();

        final dueItems = yearItems.where((e) => !e.hasPaid).toList();
        final paidItems = yearItems.where((e) => e.hasPaid).toList();

        final filteredItems = _selectedFilter == 0 ? dueItems : paidItems;

        final double overallTotalDue = allItems
            .where((e) => !e.hasPaid)
            .fold(0.0, (sum, e) => sum + e.examFee);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildFilterBar(
              availableYears: availableYears,
              dueCount: dueItems.length,
              paidCount: paidItems.length,
            ),
            const SizedBox(height: 10),
            _buildSummaryCard(
              yearItems: yearItems,
              overallTotalDue: overallTotalDue,
            ),
            const SizedBox(height: 10),
            if (filteredItems.isEmpty)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 24, horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Text(
                  _selectedFilter == 0
                      ? 'No unpaid exam fees for selected filters.'
                      : 'No paid exam fees for selected filters.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.black54, fontSize: 13),
                ),
              )
            else
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFFAFAFA),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filteredItems.length,
                  separatorBuilder: (context, index) => const Divider(
                    height: 1,
                    color: Color(0xFFEEEEEE),
                  ),
                  itemBuilder: (context, index) =>
                      _buildExamFeeTile(filteredItems[index]),
                ),
              ),
          ],
        );
      },
    );
  }
}
