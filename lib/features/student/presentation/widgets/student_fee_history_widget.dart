import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../fee/domain/entities/fee_record.dart';
import '../../../fee/presentation/providers/fee_provider.dart';
import '../../../fee/presentation/screens/fee_payment_screen.dart';
import '../providers/student_provider.dart';
import '../../../profile/presentation/providers/profile_provider.dart';
import '../../../../core/services/sms_service.dart';

class StudentFeeHistoryWidget extends StatefulWidget {
  final int studentId;

  const StudentFeeHistoryWidget({super.key, required this.studentId});

  @override
  State<StudentFeeHistoryWidget> createState() =>
      _StudentFeeHistoryWidgetState();
}

class _StudentFeeHistoryWidgetState extends State<StudentFeeHistoryWidget> {
  static final NumberFormat _currencyFormatter = NumberFormat('#,##0.##');

  static const Color _dueColor = Color(0xFFC62828);
  static const Color _dueBgColor = Color(0xFFFFEBEE);
  static const Color _dueBorderColor = Color(0xFFFFCDD2);

  static const Color _paidColor = Color(0xFF2B9348);
  static const Color _paidBgColor = Color(0xFFE8F8EE);
  static const Color _paidBorderColor = Color(0xFFC8E6C9);

  int? _selectedYear;
  int _selectedTab = 0; // 0 for Due, 1 for Paid
  final Set<int> _sendingSmsIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<FeeProvider>().loadStudentFeeData(widget.studentId);
    });
  }

  bool _isRecordPaid(FeeRecord record) =>
      record.paidAmount >= record.totalAmount || record.isSettled;

  double _recordDue(FeeRecord record) =>
      (record.totalAmount - record.paidAmount).clamp(0.0, double.infinity);

  String _formatAmount(double amount) => _currencyFormatter.format(amount);

  ({String batchName, String schedule}) _parseBatchInfo(FeeRecord record) {
    String batchName = 'General Fee';
    final snapshot = record.batchDetailsSnapshot;
    if (snapshot != null && snapshot.isNotEmpty) {
      batchName = snapshot;
      if (batchName.contains('(')) {
        batchName = batchName.split('(').first.trim();
      }
    } else if (record.studentClass != null && record.studentClass!.isNotEmpty) {
      batchName = 'Class ${record.studentClass}';
    }

    String scheduleStr = '';
    if (snapshot != null && snapshot.contains('(')) {
      final int start = snapshot.indexOf('(') + 1;
      final int end = snapshot.indexOf(')');
      if (end > start) {
        scheduleStr = snapshot.substring(start, end).trim();
      }
    }

    return (batchName: batchName, schedule: scheduleStr);
  }

  String _formatPeriodRange(List<FeeRecord> records) {
    if (records.isEmpty) return '-';
    FeeRecord earliest = records.first;
    FeeRecord latest = records.first;
    int minKey = earliest.year * 12 + earliest.month;
    int maxKey = minKey;

    for (final r in records) {
      final key = r.year * 12 + r.month;
      if (key < minKey) {
        minKey = key;
        earliest = r;
      }
      if (key > maxKey) {
        maxKey = key;
        latest = r;
      }
    }

    final startDate = DateTime(earliest.year, earliest.month.clamp(1, 12));
    final endDate = DateTime(latest.year, latest.month.clamp(1, 12));

    if (earliest.year == latest.year && earliest.month == latest.month) {
      return DateFormat('MMM yyyy').format(startDate);
    }
    if (earliest.year == latest.year) {
      return '${DateFormat('MMM').format(startDate)} – ${DateFormat('MMM yyyy').format(endDate)}';
    }
    return '${DateFormat('MMM yyyy').format(startDate)} – ${DateFormat('MMM yyyy').format(endDate)}';
  }

  Widget _buildTabButton(String title, int count, int index) {
    final isSelected = _selectedTab == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTab = index;
          });
        },
        child: Container(
          height: double.infinity,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 8),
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
              '$title ($count)',
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.black87 : Colors.black54,
                fontSize: 13,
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
            height: 42,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            padding: const EdgeInsets.all(4),
            child: Row(
              children: [
                _buildTabButton('Due', dueCount, 0),
                _buildTabButton('Paid', paidCount, 1),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int?>(
              value: _selectedYear,
              hint: const Text(
                'All Years',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              style: const TextStyle(
                fontSize: 13,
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
              onChanged: (val) {
                setState(() {
                  _selectedYear = val;
                });
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDueSummaryCard({
    required List<FeeRecord> dueRecords,
    required double overallTotalDue,
  }) {
    final double totalDue =
        dueRecords.fold(0.0, (sum, r) => sum + _recordDue(r));
    final double totalBilled =
        dueRecords.fold(0.0, (sum, r) => sum + r.totalAmount);
    final double totalPartialPaid =
        dueRecords.fold(0.0, (sum, r) => sum + r.paidAmount);
    final int uniqueMonths =
        dueRecords.map((r) => r.year * 12 + r.month).toSet().length;
    final bool hasOtherYearDue =
        _selectedYear != null && overallTotalDue > totalDue + 0.01;

    if (dueRecords.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _paidBgColor.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _paidBorderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _paidBgColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.check_circle_outline_rounded,
                    color: _paidColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedYear == null
                            ? 'Total Due'
                            : 'Due in $_selectedYear',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        '৳ 0',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _paidColor,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: _paidBorderColor),
                  ),
                  child: const Text(
                    'All Clear',
                    style: TextStyle(
                      color: _paidColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            if (hasOtherYearDue) ...[
              const SizedBox(height: 12),
              _buildOtherYearsNotice(overallTotalDue),
            ],
          ],
        ),
      );
    }

    // Group due amounts by batch for multi-batch clarity
    final Map<String, ({double due, Set<int> months})> batchTotals = {};
    for (final r in dueRecords) {
      final batchName = _parseBatchInfo(r).batchName;
      final existing = batchTotals[batchName];
      final monthKey = r.year * 12 + r.month;
      if (existing == null) {
        batchTotals[batchName] = (
          due: _recordDue(r),
          months: {monthKey},
        );
      } else {
        existing.months.add(monthKey);
        batchTotals[batchName] = (
          due: existing.due + _recordDue(r),
          months: existing.months,
        );
      }
    }
    final batchEntries = batchTotals.entries.toList()
      ..sort((a, b) => b.value.due.compareTo(a.value.due));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF8F8), Color(0xFFFFF1F2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _dueBorderColor),
        boxShadow: [
          BoxShadow(
            color: _dueColor.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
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
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _dueBgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _dueBorderColor),
                ),
                child: const Icon(
                  Icons.account_balance_wallet_outlined,
                  color: _dueColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedYear == null
                          ? 'Total Due (All Years)'
                          : 'Total Due ($_selectedYear)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '৳ ${_formatAmount(totalDue)}',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _dueColor,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _dueBorderColor),
                ),
                child: Text(
                  '$uniqueMonths ${uniqueMonths == 1 ? 'Month' : 'Months'}',
                  style: const TextStyle(
                    color: _dueColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 22, thickness: 1, color: _dueBorderColor),
          _buildSummaryMetricsRow(
            leftLabel: 'Due Period',
            leftValue: _formatPeriodRange(dueRecords),
            centerLabel: 'Unpaid Bills',
            centerValue: '${dueRecords.length}',
            rightLabel: totalPartialPaid > 0 ? 'Partial Paid' : 'Total Fee',
            rightValue:
                '৳ ${_formatAmount(totalPartialPaid > 0 ? totalPartialPaid : totalBilled)}',
            rightValueColor:
                totalPartialPaid > 0 ? _paidColor : Colors.black87,
            dividerColor: _dueBorderColor,
          ),
          if (batchEntries.length > 1) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: _dueBorderColor.withValues(alpha: 0.8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'By Batch',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ...batchEntries.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final item = entry.value;
                    final mCount = item.value.months.length;
                    return Padding(
                      padding: EdgeInsets.only(top: idx == 0 ? 0 : 5),
                      child: Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: _dueColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${item.key} ($mCount mo)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Colors.black87,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            '৳ ${_formatAmount(item.value.due)}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: _dueColor,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],
          if (hasOtherYearDue) ...[
            const SizedBox(height: 10),
            _buildOtherYearsNotice(overallTotalDue),
          ],
        ],
      ),
    );
  }

  Widget _buildOtherYearsNotice(double overallTotalDue) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.amber.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.amber.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 15, color: Colors.amber.shade900),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'All years total due: ৳ ${_formatAmount(overallTotalDue)}',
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
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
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
    );
  }

  Widget _buildPaidSummaryCard(List<FeeRecord> paidRecords) {
    final double totalPaid =
        paidRecords.fold(0.0, (sum, r) => sum + r.paidAmount);
    final int uniqueMonths =
        paidRecords.map((r) => r.year * 12 + r.month).toSet().length;
    final int uniqueBatches =
        paidRecords.map((r) => _parseBatchInfo(r).batchName).toSet().length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _paidBgColor.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _paidBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _paidBgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _paidBorderColor),
                ),
                child: const Icon(
                  Icons.verified_outlined,
                  color: _paidColor,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _selectedYear == null
                          ? 'Total Paid (All Years)'
                          : 'Total Paid ($_selectedYear)',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '৳ ${_formatAmount(totalPaid)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: _paidColor,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _paidBorderColor),
                ),
                child: Text(
                  '$uniqueMonths ${uniqueMonths == 1 ? 'Month' : 'Months'}',
                  style: const TextStyle(
                    color: _paidColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          if (paidRecords.isNotEmpty) ...[
            const Divider(height: 22, thickness: 1, color: _paidBorderColor),
            _buildSummaryMetricsRow(
              leftLabel: 'Period',
              leftValue: _formatPeriodRange(paidRecords),
              centerLabel: 'Paid Bills',
              centerValue: '${paidRecords.length}',
              rightLabel: 'Batches',
              rightValue: '$uniqueBatches',
              rightValueColor: Colors.black87,
              dividerColor: _paidBorderColor,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSummaryMetricsRow({
    required String leftLabel,
    required String leftValue,
    required String centerLabel,
    required String centerValue,
    required String rightLabel,
    required String rightValue,
    required Color rightValueColor,
    required Color dividerColor,
  }) {
    return Row(
      children: [
        Expanded(
          flex: 4,
          child: _buildMetricCell(
            label: leftLabel,
            value: leftValue,
            alignment: CrossAxisAlignment.start,
          ),
        ),
        Container(width: 1, height: 28, color: dividerColor),
        Expanded(
          flex: 3,
          child: _buildMetricCell(
            label: centerLabel,
            value: centerValue,
            alignment: CrossAxisAlignment.center,
          ),
        ),
        Container(width: 1, height: 28, color: dividerColor),
        Expanded(
          flex: 3,
          child: _buildMetricCell(
            label: rightLabel,
            value: rightValue,
            alignment: CrossAxisAlignment.end,
            valueColor: rightValueColor,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCell({
    required String label,
    required String value,
    required CrossAxisAlignment alignment,
    Color valueColor = Colors.black87,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Column(
        crossAxisAlignment: alignment,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordTile(FeeRecord record) {
    final isPaid = _isRecordPaid(record);
    final monthName = DateFormat('MMMM')
        .format(DateTime(record.year, record.month.clamp(1, 12)));
    final yearMonthStr = '$monthName ${record.year}';
    final batchInfo = _parseBatchInfo(record);
    final double dueAmount = _recordDue(record);

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_outlined,
              color: Color(0xFF2E7D32),
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  batchInfo.batchName,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  yearMonthStr,
                  style: TextStyle(
                    color: Colors.black87.withValues(alpha: 0.72),
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (batchInfo.schedule.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    batchInfo.schedule,
                    style: const TextStyle(
                      color: Colors.black54,
                      fontSize: 12,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'Total: ৳${_formatAmount(record.totalAmount)}  |  Paid: ৳${_formatAmount(record.paidAmount)}',
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
                if (record.note != null && record.note!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.amber.shade200),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.notes,
                          size: 12,
                          color: Colors.amber.shade800,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            record.note!,
                            style: TextStyle(
                              color: Colors.amber.shade800,
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: isPaid ? _paidBgColor : _dueBgColor,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isPaid ? 'Paid' : 'Due: ৳${_formatAmount(dueAmount)}',
                  style: TextStyle(
                    color: isPaid ? _paidColor : _dueColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              if (!isPaid)
                InkWell(
                  borderRadius: BorderRadius.circular(6),
                  onTap: () {
                    final studentName = record.studentName ?? 'Student';
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FeePaymentScreen(
                          studentId: widget.studentId,
                          studentName: studentName,
                          feeRecord: record,
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE3F2FD),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.payment, size: 14, color: Colors.blue),
                        SizedBox(width: 4),
                        Text(
                          'Pay',
                          style: TextStyle(
                            color: Colors.blue,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                _buildSmsButton(record, monthName),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSmsButton(FeeRecord record, String monthName) {
    final recordId = record.id;
    final isSending = recordId != null && _sendingSmsIds.contains(recordId);

    return InkWell(
      borderRadius: BorderRadius.circular(6),
      onTap: isSending
          ? null
          : () async {
              if (recordId == null || _sendingSmsIds.contains(recordId)) return;
              final studentProvider = context.read<StudentProvider>();
              final profileProvider = context.read<ProfileProvider>();
              final messenger = ScaffoldMessenger.of(context);
              setState(() => _sendingSmsIds.add(recordId));

              try {
                final phone =
                    await studentProvider.fetchStudentPhone(widget.studentId);
                if (!mounted) return;
                if (phone != null && phone.trim().isNotEmpty) {
                  final studentName = (record.studentName != null &&
                          record.studentName!.trim().isNotEmpty)
                      ? record.studentName!.trim()
                      : 'Student';
                  final profile = profileProvider.profile;
                  final shortName = profile?.instituteShortName ??
                      profile?.instituteName ??
                      'Institute';
                  final ownerName = profile?.ownerName ?? 'Admin';
                  final batchPart =
                      SmsService.formatBatchPart(record.batchDetailsSnapshot);
                  final amountPart = record.paidAmount > 0
                      ? 'fee payment of Tk. ${record.paidAmount.toStringAsFixed(0)}'
                      : 'fee';
                  final message =
                      '[$shortName]\nDear $studentName, your $amountPart for $monthName ${record.year}$batchPart has been received. Thank you!\n-$ownerName';

                  final res =
                      await SmsService.sendSms(phone: phone, message: message);
                  if (!mounted) return;
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(
                        res.message ??
                            (res.success
                                ? 'SMS processed successfully.'
                                : 'Could not send SMS.'),
                      ),
                      backgroundColor:
                          res.success ? _paidColor : Colors.orange,
                    ),
                  );
                } else {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Student has no phone number.'),
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  messenger.showSnackBar(
                    SnackBar(content: Text('Error sending SMS: $e')),
                  );
                }
              } finally {
                if (mounted) {
                  setState(() => _sendingSmsIds.remove(recordId));
                }
              }
            },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: _paidBgColor,
          borderRadius: BorderRadius.circular(6),
        ),
        child: isSending
            ? const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _paidColor,
                ),
              )
            : const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.message, size: 14, color: _paidColor),
                  SizedBox(width: 4),
                  Text(
                    'Message',
                    style: TextStyle(
                      color: _paidColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Consumer<FeeProvider>(
          builder: (context, provider, child) {
            if (provider.isLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (provider.errorMessage != null) {
              return Center(child: Text('Error: ${provider.errorMessage}'));
            }

            final allRecords = provider.studentFeeRecords;
            if (allRecords.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text('No fee records found for this student.'),
              );
            }

            final availableYears =
                allRecords.map((e) => e.year).toSet().toList()
                  ..sort((a, b) => b.compareTo(a));

            final yearRecords = _selectedYear == null
                ? allRecords
                : allRecords.where((r) => r.year == _selectedYear).toList();

            final dueRecords =
                yearRecords.where((r) => !_isRecordPaid(r)).toList();
            final paidRecords =
                yearRecords.where((r) => _isRecordPaid(r)).toList();
            final filteredRecords =
                _selectedTab == 0 ? dueRecords : paidRecords;

            final double overallTotalDue = allRecords
                .where((r) => !_isRecordPaid(r))
                .fold(0.0, (sum, r) => sum + _recordDue(r));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFilterBar(
                  availableYears: availableYears,
                  dueCount: dueRecords.length,
                  paidCount: paidRecords.length,
                ),
                const SizedBox(height: 14),
                if (_selectedTab == 0)
                  _buildDueSummaryCard(
                    dueRecords: dueRecords,
                    overallTotalDue: overallTotalDue,
                  )
                else
                  _buildPaidSummaryCard(paidRecords),
                const SizedBox(height: 14),
                if (filteredRecords.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 28,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Text(
                      _selectedTab == 0
                          ? 'No due records found for selected filters.'
                          : 'No paid records found for selected filters.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 13.5,
                      ),
                    ),
                  )
                else
                  Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAFAFA),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredRecords.length,
                      separatorBuilder: (context, index) => const Divider(
                        height: 1,
                        color: Color(0xFFEEEEEE),
                      ),
                      itemBuilder: (context, index) =>
                          _buildRecordTile(filteredRecords[index]),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
