import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import '../db.dart';

enum PeriodType { week, month, year }

class Prognostics extends StatefulWidget {
  const Prognostics({super.key});

  @override
  State<Prognostics> createState() => _PrognosticsState();
}

class _PrognosticsState extends State<Prognostics> {
  DateTime _referenceDate = DateTime.now();
  PeriodType _selectedPeriodType = PeriodType.month;
  final DbProvider _db = DbProvider.instance;

  final ScrollController _futureScrollController = ScrollController();

  List<Account> _accounts = [];
  int _selectedAccountIndex = 0;

  Account? get _selectedAccount =>
      _accounts.isEmpty ? null : _accounts[_selectedAccountIndex];

  List<Expense> _allExpenses = [];
  String? _selectedCategoryForRadar;

  final List<String> _fixedExpenseTypes = [
    "groceries",
    "drugstore",
    "present",
    "entertainment",
    "other",
    "impuls",
  ];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _futureScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    final accounts = await _db.getAllAccounts() ?? [];
    if (!mounted) return;

    Account? selected;
    int selectedIndex = 0;

    if (accounts.isNotEmpty) {
      selected = accounts.first;
      selectedIndex = 0;
    }

    List<Expense> expenses = [];
    if (selected != null) {
      expenses = await _db.getAllExpensesFromAccount(selected.name) ?? [];
    }

    if (!mounted) return;

    setState(() {
      _accounts = accounts;
      _selectedAccountIndex = selectedIndex;
      _allExpenses = expenses;
      _selectedCategoryForRadar = _fixedExpenseTypes.first;
    });
  }

  Future<void> _changeAccount(int delta) async {
    if (_accounts.isEmpty) return;

    final fixedIndex = (_selectedAccountIndex + delta) % _accounts.length;
    final safeIndex = fixedIndex < 0
        ? fixedIndex + _accounts.length
        : fixedIndex;

    final acc = _accounts[safeIndex];
    final expenses = await _db.getAllExpensesFromAccount(acc.name) ?? [];

    if (!mounted) return;

    setState(() {
      _selectedAccountIndex = safeIndex;
      _allExpenses = expenses;
    });
  }

  void _changePeriod(int delta) {
    setState(() {
      switch (_selectedPeriodType) {
        case PeriodType.week:
          _referenceDate = _referenceDate.add(Duration(days: 7 * delta));
          break;
        case PeriodType.month:
          _referenceDate = DateTime(
            _referenceDate.year,
            _referenceDate.month + delta,
            1,
          );
          break;
        case PeriodType.year:
          _referenceDate = DateTime(_referenceDate.year + delta, 1, 1);
          break;
      }
    });
  }

  (DateTime, DateTime) _getPeriodRange() {
    switch (_selectedPeriodType) {
      case PeriodType.week:
        final daysToSubtract = _referenceDate.weekday - 1;
        final start = DateTime(
          _referenceDate.year,
          _referenceDate.month,
          _referenceDate.day - daysToSubtract,
          0,
          0,
          0,
        );
        final end = start.add(
          const Duration(days: 6, hours: 23, minutes: 59, seconds: 59),
        );
        return (start, end);
      case PeriodType.month:
        final start = DateTime(
          _referenceDate.year,
          _referenceDate.month,
          1,
          0,
          0,
          0,
        );
        final end = DateTime(
          _referenceDate.year,
          _referenceDate.month + 1,
          0,
          23,
          59,
          59,
        );
        return (start, end);
      case PeriodType.year:
        final start = DateTime(_referenceDate.year, 1, 1, 0, 0, 0);
        final end = DateTime(_referenceDate.year, 12, 31, 23, 59, 59);
        return (start, end);
    }
  }

  String _getPeriodLabel() {
    final range = _getPeriodRange();
    switch (_selectedPeriodType) {
      case PeriodType.week:
        return "${DateFormat('dd.MM').format(range.$1)} - ${DateFormat('dd.MM.yyyy').format(range.$2)}";
      case PeriodType.month:
        return DateFormat.yMMMM('en_US').format(_referenceDate);
      case PeriodType.year:
        return DateFormat.y().format(_referenceDate);
    }
  }

  List<Expense> _projectInRange(DateTime start, DateTime end) {
    List<Expense> projected = [];
    for (var expense in _allExpenses) {
      if (expense.repeatingIntervall == 'Never') {
        if (!expense.date.isBefore(start) && !expense.date.isAfter(end)) {
          projected.add(expense);
        }
        continue;
      }

      DateTime current = expense.date;
      while (current.isBefore(start)) {
        if (expense.repeatingIntervall == 'Every Day') {
          current = current.add(const Duration(days: 1));
        } else if (expense.repeatingIntervall == 'Every Week') {
          current = current.add(const Duration(days: 7));
        } else if (expense.repeatingIntervall == 'Every Month') {
          current = DateTime(current.year, current.month + 1, current.day);
        } else if (expense.repeatingIntervall == 'Every Year') {
          current = DateTime(current.year + 1, current.month, current.day);
        } else {
          break;
        }
      }

      while (!current.isAfter(end)) {
        if (!current.isBefore(start)) {
          projected.add(
            Expense(
              id: expense.id,
              title: expense.title,
              date: current,
              type: expense.type,
              amount: expense.amount,
              emotion: expense.emotion,
              repeatingIntervall: expense.repeatingIntervall,
              accountName: expense.accountName,
              isImpulse: expense.isImpulse,
              repeatingFrom: expense.repeatingFrom,
              repeatingTill: expense.repeatingTill,
            ),
          );
        }

        if (expense.repeatingIntervall == 'Every Day') {
          current = current.add(const Duration(days: 1));
        } else if (expense.repeatingIntervall == 'Every Week') {
          current = current.add(const Duration(days: 7));
        } else if (expense.repeatingIntervall == 'Every Month') {
          current = DateTime(current.year, current.month + 1, current.day);
        } else if (expense.repeatingIntervall == 'Every Year') {
          current = DateTime(current.year + 1, current.month, current.day);
        } else {
          break;
        }
      }
    }
    projected.sort((a, b) => a.date.compareTo(b.date));
    return projected;
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedAccount == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFDCE8F9),
        appBar: AppBar(
          backgroundColor: const Color(0xFF6495ED),
          title: const Text(
            'Prognostics',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        body: const Center(child: Text('No account created yet')),
      );
    }

    final range = _getPeriodRange();
    final periodExpenses = _projectInRange(range.$1, range.$2);
    final futureStart = DateTime(
      range.$2.year,
      range.$2.month,
      range.$2.day + 1,
    );
    final futureEnd = futureStart.add(const Duration(days: 365)); // oder länger
    final futureExpenses = _projectInRange(futureStart, futureEnd);

    final totalFutureNet = futureExpenses.fold(
      0.0,
      (sum, item) => sum + item.amount,
    );

    return Scaffold(
      backgroundColor: const Color(0xFFDCE8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6495ED),
        elevation: 0,
        title: const Text(
          'Prognostics',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        children: [
          // Controls Card (Account + Period)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              children: [
                _buildAccountControl(),
                const SizedBox(height: 12),
                _buildPeriodControl(),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Planned Card
          _buildSummaryCard(futureExpenses, totalFutureNet),
          const SizedBox(height: 16),

          // Tips & Facts Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      color: Colors.green,
                      size: 24,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Tips & Facts',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.black12),
                  ),
                  child: const Text(
                    'Here are some tips and facts about your spending habits.',
                    style: TextStyle(fontSize: 14, color: Colors.black87),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Bar Chart Title
          const Text(
            'Number of Expenses per Category',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          _buildBarChart(periodExpenses),

          const SizedBox(height: 32),

          // Emotion Chart Header with Dropdown
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Emotion distribution',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              SizedBox(width: 130, child: _buildCategorySelector()),
            ],
          ),
          const SizedBox(height: 12),
          _buildRadarChart(periodExpenses),

          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildAccountControl() {
    final acc = _selectedAccount;
    return Row(
      children: [
        const Text(
          'Account',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 20),
          onPressed: () => _changeAccount(-1),
        ),
        Text(
          acc?.name ?? 'No account',
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right, size: 20),
          onPressed: () => _changeAccount(1),
        ),
      ],
    );
  }

  Widget _buildPeriodControl() {
    return Row(
      children: [
        SizedBox(
          width: 90,
          child: _buildStyledSelector<PeriodType>(
            hint: 'Period',
            value: _selectedPeriodType,
            items: [
              DropdownMenuItem(
                value: PeriodType.week,
                child: const Text('Week'),
              ),
              DropdownMenuItem(
                value: PeriodType.month,
                child: const Text('Month'),
              ),
              DropdownMenuItem(
                value: PeriodType.year,
                child: const Text('Year'),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _selectedPeriodType = val);
            },
          ),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 20),
          onPressed: () => _changePeriod(-1),
        ),
        Text(
          _getPeriodLabel(),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        IconButton(
          icon: const Icon(Icons.chevron_right, size: 20),
          onPressed: () => _changePeriod(1),
        ),
      ],
    );
  }

  Widget _buildCategorySelector() {
    return _buildStyledSelector<String>(
      hint: 'Type',
      value: _selectedCategoryForRadar,
      items: _fixedExpenseTypes
          .map(
            (c) => DropdownMenuItem(
              value: c,
              child: Text(c, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(),
      onChanged: (val) => setState(() => _selectedCategoryForRadar = val),
    );
  }

  Widget _buildStyledSelector<T>({
    required String hint,
    required T? value,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: Colors.black12),
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          hint: Text(hint, style: const TextStyle(fontSize: 12)),
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.black54),
          items: items,
          onChanged: onChanged,
          dropdownColor: Colors.white,
          style: const TextStyle(color: Colors.black, fontSize: 13),
        ),
      ),
    );
  }

  Widget _buildSummaryCard(List<Expense> futureExpenses, double periodTotal) {
    final sign = periodTotal >= 0 ? '+' : '-';
    final valueText = '$sign${periodTotal.abs().toStringAsFixed(2)} €';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.7),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total future expenses:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              Text(
                valueText,
                style: TextStyle(
                  color: periodTotal >= 0 ? Colors.green : Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Upcoming Future Expenses:',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey,
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(),
          SizedBox(
            height: 100,
            child: futureExpenses.isEmpty
                ? const Center(
                    child: Text(
                      'No future expenses',
                      style: TextStyle(color: Colors.grey),
                    ),
                  )
                : Scrollbar(
                    controller: _futureScrollController,
                    thumbVisibility: true,
                    child: ListView.builder(
                      controller: _futureScrollController,
                      itemCount: futureExpenses.length,
                      itemBuilder: (context, index) {
                        final e = futureExpenses[index];
                        final value = e.amount;
                        final sign = value >= 0 ? '+' : '-';
                        return ListTile(
                          dense: true,
                          visualDensity: VisualDensity.compact,
                          title: Text(
                            e.title,
                            style: const TextStyle(fontSize: 13),
                          ),
                          subtitle: Text(
                            DateFormat('dd.MM').format(e.date),
                            style: const TextStyle(fontSize: 11),
                          ),
                          trailing: Text(
                            '$sign${value.abs().toStringAsFixed(2)} €',
                            style: TextStyle(
                              color: value < 0 ? Colors.red : Colors.green,
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<Expense> data) {
    Map<String, int> counts = {for (var type in _fixedExpenseTypes) type: 0};
    int impulseCount = 0;

    for (final e in data) {
      if (e.amount >= 0) continue;
      final t = e.type.trim().toLowerCase();
      if (counts.containsKey(t)) {
        counts[t] = counts[t]! + 1;
      } else {
        counts["other"] = (counts["other"] ?? 0) + 1;
      }
      if (e.isImpulse) impulseCount++;
    }
    counts["impuls"] = impulseCount;

    final maxVal = counts.values.reduce((a, b) => a > b ? a : b).toDouble();
    final double maxY = maxVal < 5 ? 5 : maxVal + 1;

    return Row(
      children: [
        const RotatedBox(
          quarterTurns: 3,
          child: Text(
            'number of expenses',
            style: TextStyle(fontSize: 10, color: Colors.black54),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                barTouchData: BarTouchData(enabled: false),
                alignment: BarChartAlignment.spaceAround,
                maxY: maxY,
                barGroups: _fixedExpenseTypes.asMap().entries.map((entry) {
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: counts[entry.value]!.toDouble(),
                        color: const Color(0xFF2196F3),
                        width: 16,
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(4),
                          topRight: Radius.circular(4),
                        ),
                      ),
                    ],
                  );
                }).toList(),
                titlesData: FlTitlesData(
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (i >= 0 && i < _fixedExpenseTypes.length) {
                          return Padding(
                            padding: const EdgeInsets.only(top: 8.0),
                            child: Text(
                              _fixedExpenseTypes[i],
                              style: const TextStyle(
                                fontSize: 8,
                                color: Colors.black54,
                              ),
                            ),
                          );
                        }
                        return const SizedBox();
                      },
                    ),
                  ),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 25,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        if (value == value.toInt())
                          return Text(
                            value.toInt().toString(),
                            style: const TextStyle(
                              fontSize: 8,
                              color: Colors.black54,
                            ),
                          );
                        return const SizedBox();
                      },
                    ),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  horizontalInterval: 1,
                  getDrawingHorizontalLine: (value) =>
                      FlLine(color: Colors.black12, strokeWidth: 0.5),
                ),
                borderData: FlBorderData(show: false),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRadarChart(List<Expense> data) {
    if (_selectedCategoryForRadar == null)
      return const SizedBox(
        height: 100,
        child: Center(child: Text('Select a type')),
      );

    final filtered = data
        .where((e) {
          if (_selectedCategoryForRadar == "impuls") return e.isImpulse;
          return e.type == _selectedCategoryForRadar;
        })
        .where((e) => e.amount < 0 && e.emotion.isNotEmpty)
        .toList();

    if (filtered.isEmpty)
      return const SizedBox(
        height: 100,
        child: Center(
          child: Text(
            'Not enough emotion data',
            style: TextStyle(color: Colors.grey),
          ),
        ),
      );

    Map<String, double> emotionCounts = {
      'sad': 0,
      'happy': 0,
      'mad': 0,
      'hungry': 0,
      'unsure': 0,
    };
    for (var e in filtered) {
      if (emotionCounts.containsKey(e.emotion))
        emotionCounts[e.emotion] = emotionCounts[e.emotion]! + 1;
    }

    return SizedBox(
      height: 240,
      child: RadarChart(
        RadarChartData(
          radarTouchData: RadarTouchData(enabled: false),
          radarShape: RadarShape.polygon,
          dataSets: [
            RadarDataSet(
              fillColor: const Color(0xFF2196F3).withOpacity(0.3),
              borderColor: const Color(0xFF2196F3),
              entryRadius: 2,
              dataEntries: [
                RadarEntry(value: emotionCounts['sad']!),
                RadarEntry(value: emotionCounts['happy']!),
                RadarEntry(value: emotionCounts['mad']!),
                RadarEntry(value: emotionCounts['unsure']!),
                RadarEntry(value: emotionCounts['hungry']!),
              ],
            ),
          ],
          getTitle: (index, angle) {
            switch (index) {
              case 0:
                return RadarChartTitle(
                  text: '😔 ${emotionCounts['sad']!.toInt()}',
                );
              case 1:
                return RadarChartTitle(
                  text: '😄 ${emotionCounts['happy']!.toInt()}',
                );
              case 2:
                return RadarChartTitle(
                  text: '😡 ${emotionCounts['mad']!.toInt()}',
                );
              case 3:
                return RadarChartTitle(
                  text: '🤷 ${emotionCounts['unsure']!.toInt()}',
                );
              case 4:
                return RadarChartTitle(
                  text: '😋 ${emotionCounts['hungry']!.toInt()}',
                );
              default:
                return const RadarChartTitle(text: '');
            }
          },
          tickCount: 1,
          gridBorderData: const BorderSide(color: Colors.black12, width: 0.5),
          radarBorderData: const BorderSide(color: Colors.transparent),
        ),
      ),
    );
  }
}
