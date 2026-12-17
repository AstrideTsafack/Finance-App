import 'package:finance/db.dart';
import 'package:finance/pages/add.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'edit_expense.dart';

class ExpenseList extends StatefulWidget {
  final DateTime day;

  const ExpenseList(this.day, {super.key});

  @override
  State<ExpenseList> createState() => _ExpenseListState();
}

class _ExpenseListState extends State<ExpenseList> {
  final db = DbProvider.instance;

  late Future<List<Expense>> _expensesFuture;
  final Set<int> _selectedIds = {};

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<List<Expense>> _loadExpenses() async {
    final list = await db.getExpenseByDate(widget.day);
    return list ?? <Expense>[];
  }

  Future<void> _refresh() async {
    setState(() {
      _expensesFuture = _loadExpenses();
      _selectedIds.clear();
    });
  }

  void _toggleSelection(int id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  bool get _canEdit => _selectedIds.length == 1;

  bool get _canDelete => _selectedIds.isNotEmpty;

  Future<void> _confirmDeleteSelected(List<Expense> expenses) async {
    if (!_canDelete) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete expenses?'),
        content: Text(
          'Do you really want to delete ${_selectedIds.length} transaction(s)?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    bool allOk = true;
    for (final id in _selectedIds) {
      final expense = expenses.firstWhere((e) => e.id == id);
      final ok = await db.deleteExpense(expense);
      if (!ok) allOk = false;
    }

    if (!mounted) return;

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(allOk ? 'Success' : 'Error'),
        content: Text(
          allOk
              ? 'Selected items deleted.'
              : 'Some items could not be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );

    _refresh();
  }

  Future<void> _editSelected(List<Expense> expenses) async {
    if (!_canEdit) return;
    final id = _selectedIds.first;

    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditingExpensePage(expenseId: id),
      ),
    );

    if (changed == true) {
      _refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateLabel = DateFormat('dd.MM.yyyy').format(widget.day);

    return Scaffold(
      backgroundColor: const Color(0xFFDCE8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6495ED),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Transactions ($dateLabel)',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: FutureBuilder<List<Expense>>(
        future: _expensesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final expenses = snapshot.data ?? <Expense>[];

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: expenses.isEmpty
                      ? const Center(
                          child: Text('No expenses added for this day'),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(20),
                          itemCount: expenses.length,
                          itemBuilder: (context, index) {
                            final e = expenses[index];
                            final selected = _selectedIds.contains(e.id);
                            final sign = e.amount >= 0 ? '+' : '';
                            final amountText =
                                '$sign${e.amount.toStringAsFixed(2)} €';

                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.05),
                                    blurRadius: 10,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ListTile(
                                leading: Icon(
                                  selected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: selected ? Colors.blue : Colors.grey,
                                ),
                                title: Text(
                                  e.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  "${e.type.isEmpty ? 'Income' : e.type} ${isExpenseType(e.type) ? (emotions[e.emotion] ?? '') : ''}",
                                ),
                                trailing: Text(
                                  amountText,
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: e.amount < 0
                                        ? Colors.red
                                        : Colors.green,
                                  ),
                                ),
                                onTap: () => _toggleSelection(e.id),
                              ),
                            );
                          },
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(20.0),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.redAccent,
                          side: const BorderSide(color: Colors.redAccent),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _canDelete
                            ? () => _confirmDeleteSelected(expenses)
                            : null,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Erase'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2196F3),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _canEdit
                            ? () => _editSelected(expenses)
                            : null,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Edit'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  bool isExpenseType(String type) {
    return expenseTypes.containsKey(type);
  }
}
