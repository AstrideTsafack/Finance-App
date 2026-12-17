import 'package:finance/db.dart';
import 'package:finance/pages/calendar_select_filters.dart';
import 'package:finance/pages/expense_list.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const Map<String, Color> expenseTypeToColor = {
  "groceries": Colors.blue,
  "drugstore": Colors.black,
  "present": Colors.cyan,
  "entertainment": Colors.orange,
  "other": Colors.greenAccent,
};

class Calendar extends StatefulWidget {
  const Calendar({super.key});

  @override
  State<Calendar> createState() => _CalendarState();
}

class _CalendarState extends State<Calendar> {
  DateTime _focusedDay = DateTime.now();
  Map<DateTime, List<(String, int)>> _monthData = {};
  String? selectedFilter;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchMonthData();
  }

  Future<void> _fetchMonthData() async {
    setState(() => _isLoading = true);
    final year = _focusedDay.year;
    final month = _focusedDay.month;
    final daysInMonth = DateUtils.getDaysInMonth(year, month);

    Map<DateTime, List<(String, int)>> newItems = {};

    for (int day = 1; day <= daysInMonth; day++) {
      final date = DateTime(year, month, day);
      var res = await DbProvider.instance.getExpenseByDateGroupedByType(date);
      if (res != null && res.isNotEmpty) {
        newItems[date] = res;
      }
    }

    if (!mounted) return;
    setState(() {
      _monthData = newItems;
      _isLoading = false;
    });
  }

  void _changeMonth(int delta) {
    setState(() {
      _focusedDay = DateTime(_focusedDay.year, _focusedDay.month + delta, 1);
    });
    _fetchMonthData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFDCE8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6495ED),
        elevation: 0,
        title: const Text(
          'Calendar',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.white,
        onPressed: () async {
          final result = await Navigator.push<String>(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  CalendarSelectFilters(initialSelected: selectedFilter),
            ),
          );
          if (result != null) {
            setState(() {
              selectedFilter = result;
            });
          }
        },
        child: const Icon(Icons.search, color: Colors.blueGrey),
      ),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const SizedBox(height: 20),
                  // Month Selector Header
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          DateFormat.yMMMM().format(_focusedDay),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Navigation Bar inside the card
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF5F8FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.chevron_left),
                          onPressed: () => _changeMonth(-1),
                        ),
                        const SizedBox(width: 10),
                        Text(
                          DateFormat.yMMMM().format(_focusedDay),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(width: 10),
                        IconButton(
                          icon: const Icon(Icons.chevron_right),
                          onPressed: () => _changeMonth(1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  // Week Days Initials
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _WeekDayCell('S'),
                        _WeekDayCell('M'),
                        _WeekDayCell('T'),
                        _WeekDayCell('W'),
                        _WeekDayCell('T'),
                        _WeekDayCell('F'),
                        _WeekDayCell('S'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  // Calendar Grid
                  Expanded(
                    child: _isLoading
                        ? const Center(child: CircularProgressIndicator())
                        : _buildCalendarGrid(),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
          const SizedBox(height: 100), // Space for bottom nav and FAB
        ],
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final firstDayOfMonth = DateTime(_focusedDay.year, _focusedDay.month, 1);
    final lastDayOfMonth = DateTime(_focusedDay.year, _focusedDay.month + 1, 0);

    // Day of week for 1st day (0=Sunday, 6=Saturday in this logic)
    int offset = firstDayOfMonth.weekday % 7;

    List<Widget> dayWidgets = [];

    // Add empty cells for offset
    for (int i = 0; i < offset; i++) {
      dayWidgets.add(const SizedBox());
    }

    // Add day cells
    for (int day = 1; day <= lastDayOfMonth.day; day++) {
      final date = DateTime(_focusedDay.year, _focusedDay.month, day);
      final dayData = _monthData[date];

      dayWidgets.add(
        GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ExpenseList(date)),
            ).then((_) => _fetchMonthData()); // Refresh if data changed
          },
          child: Column(
            children: [
              Text(
                day.toString(),
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              if (dayData != null)
                Container(
                  margin: const EdgeInsets.only(top: 4),
                  height: 4,
                  width: 20,
                  decoration: BoxDecoration(
                    color: Colors.blue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return GridView.count(
      crossAxisCount: 7,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 8),
      children: dayWidgets,
    );
  }
}

class _WeekDayCell extends StatelessWidget {
  final String label;

  const _WeekDayCell(this.label);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 30,
      child: Center(
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.grey,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
