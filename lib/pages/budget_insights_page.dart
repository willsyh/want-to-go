import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../services/destination_service.dart';
import '../theme/app_theme.dart';

class BudgetInsightsPage extends StatefulWidget {
  const BudgetInsightsPage({super.key});

  @override
  State<BudgetInsightsPage> createState() => _BudgetInsightsPageState();
}

class _BudgetInsightsPageState extends State<BudgetInsightsPage> {
  List<Map<String, dynamic>> _destinations = [];
  bool _isLoading = true;

  double _thisMonthBudget = 0;
  double _thisYearBudget = 0;
  double _averageBudget = 0;
  String _highestBudgetName = '-';
  double _highestBudgetAmount = 0;
  Map<String, double> _monthlyTotals = {};
  List<Map<String, dynamic>> _recentPlanned = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final destinations = await DestinationService.fetchDestinations();
      if (mounted) {
        _destinations = destinations;
        _calculateInsights();
      }
    } catch (e) {
      debugPrint('Budget insights load error: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _calculateInsights() {
    final now = DateTime.now();
    final currentMonth = now.month;
    final currentYear = now.year;

    double monthBudget = 0;
    double yearBudget = 0;
    double budgetSum = 0;
    int budgetCount = 0;
    double highestBudget = 0;
    String highestName = '-';
    final monthlyMap = <String, double>{};
    final List<Map<String, dynamic>> recentPlanned = [];

    for (final d in _destinations) {
      final budget = d['budget'];
      if (budget == null) continue;
      final b = budget is num ? budget.toDouble() : double.tryParse(budget.toString());
      if (b == null || b <= 0) continue;

      final visitDt = _parseVisitDateTime(d);

      if (visitDt != null) {
        if (visitDt.year == currentYear && visitDt.month == currentMonth) {
          monthBudget += b;
        }
        if (visitDt.year == currentYear) {
          yearBudget += b;
        }

        final monthKey = DateFormat('yyyy-MM').format(visitDt);
        monthlyMap[monthKey] = (monthlyMap[monthKey] ?? 0) + b;
      }

      budgetSum += b;
      budgetCount++;

      if (b > highestBudget) {
        highestBudget = b;
        highestName = d['place_name'] as String? ?? '-';
      }

      if (d['status'] == 'planned') {
        recentPlanned.add(d);
      }
    }

    recentPlanned.sort((a, b) {
      final da = _parseVisitDateTime(a);
      final db = _parseVisitDateTime(b);
      if (da == null && db == null) return 0;
      if (da == null) return 1;
      if (db == null) return -1;
      return da.compareTo(db);
    });

    setState(() {
      _thisMonthBudget = monthBudget;
      _thisYearBudget = yearBudget;
      _averageBudget = budgetCount > 0 ? budgetSum / budgetCount : 0;
      _highestBudgetAmount = highestBudget;
      _highestBudgetName = highestName;
      _monthlyTotals = _buildLast12Months(monthlyMap);
      _recentPlanned = recentPlanned.take(5).toList();
    });
  }

  Map<String, double> _buildLast12Months(Map<String, double> raw) {
    final now = DateTime.now();
    final result = <String, double>{};
    for (var i = 11; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final key = DateFormat('yyyy-MM').format(date);
      final label = DateFormat('MMM').format(date);
      result[label] = raw[key] ?? 0;
    }
    return result;
  }

  DateTime? _parseVisitDateTime(Map<String, dynamic> d) {
    final raw = d['visit_datetime'];
    if (raw != null) return DateTime.tryParse(raw.toString())?.toLocal();
    final rawDate = d['visit_date'];
    if (rawDate != null) return DateTime.tryParse(rawDate.toString());
    return null;
  }

  String _formatRupiah(double value) {
    final formatter = RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))');
    final str = value.toInt().toString();
    return 'Rp ${str.replaceAllMapped(formatter, (m) => '${m[1]}.')}';
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Budget Insights'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                children: [
                  _InsightSummaryCard(
                    label: 'This Month Budget',
                    value: _formatRupiah(_thisMonthBudget),
                    icon: Icons.calendar_month_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _InsightSummaryCard(
                    label: 'This Year Budget',
                    value: _formatRupiah(_thisYearBudget),
                    icon: Icons.date_range_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _InsightSummaryCard(
                    label: 'Average Destination Budget',
                    value: _averageBudget > 0 ? _formatRupiah(_averageBudget) : '-',
                    icon: Icons.analytics_rounded,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 12),
                  _InsightSummaryCard(
                    label: 'Highest Budget Destination',
                    value: _highestBudgetAmount > 0
                        ? '${_highestBudgetName}\n${_formatRupiah(_highestBudgetAmount)}'
                        : '-',
                    icon: Icons.trending_up_rounded,
                    isDark: isDark,
                    isMultiline: _highestBudgetAmount > 0,
                  ),
                  const SizedBox(height: 28),

                  Text(
                    'Monthly Budget',
                    style: textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _MonthlyChart(
                    monthlyTotals: _monthlyTotals,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 28),

                  if (_recentPlanned.isNotEmpty) ...[
                    Text(
                      'Recent Planned Budgets',
                      style: textTheme.titleMedium?.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _RecentPlannedList(
                      items: _recentPlanned,
                      isDark: isDark,
                      formatRupiah: _formatRupiah,
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _InsightSummaryCard extends StatelessWidget {
  const _InsightSummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.isDark,
    this.isMultiline = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final bool isDark;
  final bool isMultiline;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 44,
            width: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withAlpha(28),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: textTheme.titleMedium?.copyWith(
                    fontSize: isMultiline ? 15 : 17,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: isMultiline ? 2 : 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthlyChart extends StatelessWidget {
  const _MonthlyChart({
    required this.monthlyTotals,
    required this.isDark,
  });

  final Map<String, double> monthlyTotals;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final entries = monthlyTotals.entries.toList();
    final maxY = entries.isEmpty
        ? 0.0
        : entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);

    if (maxY == 0) {
      return Container(
        height: 200,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Center(
          child: Text(
            'No budget data available',
            style: textTheme.bodyMedium,
          ),
        ),
      );
    }

    return Container(
      height: 260,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: BarChart(
        BarChartData(
          maxY: maxY * 1.2,
          alignment: BarChartAlignment.spaceAround,
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  _formatShort(rod.toY),
                  TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 30,
                getTitlesWidget: (value, meta) {
                  final index = value.toInt();
                  if (index < 0 || index >= entries.length) {
                    return const SizedBox.shrink();
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      entries[index].key,
                      style: TextStyle(
                        fontSize: 10,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondaryLight,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barGroups: List.generate(entries.length, (index) {
            final value = entries[index].value;
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: value,
                  color: AppColors.primary,
                  width: 14,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(6),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  String _formatShort(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}K';
    }
    return value.toInt().toString();
  }
}

class _RecentPlannedList extends StatelessWidget {
  const _RecentPlannedList({
    required this.items,
    required this.isDark,
    required this.formatRupiah,
  });

  final List<Map<String, dynamic>> items;
  final bool isDark;
  final String Function(double) formatRupiah;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            _PlannedBudgetRow(
              destination: items[i],
              isDark: isDark,
              formatRupiah: formatRupiah,
            ),
            if (i < items.length - 1) const Divider(height: 24),
          ],
        ],
      ),
    );
  }
}

class _PlannedBudgetRow extends StatelessWidget {
  const _PlannedBudgetRow({
    required this.destination,
    required this.isDark,
    required this.formatRupiah,
  });

  final Map<String, dynamic> destination;
  final bool isDark;
  final String Function(double) formatRupiah;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final placeName = destination['place_name'] as String? ?? '-';
    final budget = destination['budget'];
    final b = budget is num ? budget.toDouble() : double.tryParse(budget.toString());
    final visitDateTime = _parseVisitDateTime(destination);
    final visitDate = visitDateTime == null
        ? destination['visit_date']?.toString() ?? '-'
        : DateFormat('d MMM yyyy').format(visitDateTime);

    return Row(
      children: [
        const Icon(Icons.place_outlined, color: AppColors.primary, size: 20),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(placeName, style: textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(visitDate, style: textTheme.bodyMedium),
            ],
          ),
        ),
        Text(
          b != null ? formatRupiah(b) : '-',
          style: textTheme.titleMedium?.copyWith(
            color: AppColors.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  DateTime? _parseVisitDateTime(Map<String, dynamic> d) {
    final raw = d['visit_datetime'];
    if (raw != null) return DateTime.tryParse(raw.toString())?.toLocal();
    final rawDate = d['visit_date'];
    if (rawDate != null) return DateTime.tryParse(rawDate.toString());
    return null;
  }
}
