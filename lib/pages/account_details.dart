import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db.dart';

class AccountDetails extends StatefulWidget {
  final String initialAccountName;

  const AccountDetails({super.key, required this.initialAccountName});

  @override
  State<AccountDetails> createState() => _AccountDetailsState();
}

class _AccountDetailsState extends State<AccountDetails> {
  final db = DbProvider.instance;
  List<Account> _accounts = [];
  int _currentIndex = 0;
  List<Expense> _expenses = [];
  double _currentBalance = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);

    // Load all accounts to allow switching
    final accountList = await db.getAllAccounts() ?? [];
    if (accountList.isNotEmpty) {
      _accounts = accountList;
      // Find the index of the initial account
      _currentIndex = _accounts.indexWhere(
        (a) => a.name == widget.initialAccountName,
      );
      if (_currentIndex == -1) _currentIndex = 0;

      await _loadAccountData();
    }

    setState(() => _isLoading = false);
  }

  Future<void> _loadAccountData() async {
    if (_accounts.isEmpty) return;

    final selectedAccount = _accounts[_currentIndex];
    final expenses =
        await db.getAllExpensesFromAccount(selectedAccount.name) ?? [];

    // Sort expenses by date descending
    expenses.sort((a, b) => b.date.compareTo(a.date));

    double balance = selectedAccount.initialBalance;
    for (var e in expenses) {
      balance += e.amount;
    }

    setState(() {
      _expenses = expenses;
      _currentBalance = balance;
    });
  }

  void _switchAccount(int delta) {
    if (_accounts.isEmpty) return;
    setState(() {
      _currentIndex = (_currentIndex + delta) % _accounts.length;
      if (_currentIndex < 0) _currentIndex = _accounts.length - 1;
    });
    _loadAccountData();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFDCE8F9),
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_accounts.isEmpty) {
      return Scaffold(
        backgroundColor: const Color(0xFFDCE8F9),
        appBar: AppBar(
          backgroundColor: const Color(0xFF6495ED),
          title: const Text(
            'Account Details',
            style: TextStyle(color: Colors.white),
          ),
        ),
        body: const Center(child: Text('No accounts found')),
      );
    }

    final currentAccount = _accounts[_currentIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFDCE8F9),
      appBar: AppBar(
        backgroundColor: const Color(0xFF6495ED),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Account details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Account Selector
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.chevron_left,
                    size: 24,
                    color: Colors.black87,
                  ),
                  onPressed: () => _switchAccount(-1),
                ),
                Text(
                  currentAccount.name,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.chevron_right,
                    size: 24,
                    color: Colors.black87,
                  ),
                  onPressed: () => _switchAccount(1),
                ),
              ],
            ),

            Text(
              'Balance: ${NumberFormat("#,##0.00", "de_DE").format(_currentBalance)} €',
              style: const TextStyle(fontSize: 14, color: Colors.black54),
            ),

            const SizedBox(height: 24),

            // Expenses List
            Expanded(
              child: _expenses.isEmpty
                  ? const Center(
                      child: Text(
                        'No expenses added yet',
                        style: TextStyle(fontSize: 16, color: Colors.grey),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _expenses.length,
                      itemBuilder: (context, index) {
                        final expense = _expenses[index];
                        final dateStr = DateFormat(
                          'dd.MM.yy',
                        ).format(expense.date);

                        // Layout: Date - Amount - Type
                        final isIncome = expense.amount > 0;
                        final amountPrefix = isIncome ? "+" : "";
                        final amountStr =
                            "$amountPrefix${expense.amount.toStringAsFixed(2)} €";

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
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
                          child: Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: Text(
                                  dateStr,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 3,
                                child: Center(
                                  child: Text(
                                    amountStr,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: isIncome
                                          ? Colors.green
                                          : Colors.redAccent,
                                    ),
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 2,
                                child: Text(
                                  expense.type.isEmpty
                                      ? "Income"
                                      : expense.type,
                                  textAlign: TextAlign.right,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.black87,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
