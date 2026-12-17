import 'package:finance/db.dart';
import 'package:flutter/material.dart';
import 'account_details.dart';

class AccountWithBalance {
  final Account account;
  final double currentBalance;

  AccountWithBalance({required this.account, required this.currentBalance});
}

class AccountView extends StatelessWidget {
  const AccountView({
    super.key,
    required this.accountData,
    required this.onTap,
  });

  final AccountWithBalance accountData;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 4.0),
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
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
              // Icon
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFF2196F3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.credit_card,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 16),
              // Name and info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      accountData.account.name,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const Text(
                      "Primary Account", // Placeholder for extra info
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              // Amount and Holder
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "${accountData.currentBalance.toStringAsFixed(2)} €",
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  Text(
                    accountData.account.holder,
                    style: const TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AccountOverview extends StatefulWidget {
  const AccountOverview({super.key});

  @override
  State<AccountOverview> createState() => _AccountOverviewState();
}

class _AccountOverviewState extends State<AccountOverview> {
  final db = DbProvider.instance;

  List<AccountWithBalance> accountsWithBalances = [];
  double totalBalance = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshAccountList();
  }

  Future _refreshAccountList() async {
    setState(() => _isLoading = true);

    List<Account>? accountList = await db.getAllAccounts();
    List<AccountWithBalance> tempBalances = [];
    double tempTotal = 0;

    if (accountList != null) {
      for (var account in accountList) {
        List<Expense>? expenses = await db.getAllExpensesFromAccount(
          account.name,
        );
        double balance = account.initialBalance;
        if (expenses != null) {
          for (var expense in expenses) {
            balance += expense.amount;
          }
        }
        tempBalances.add(
          AccountWithBalance(account: account, currentBalance: balance),
        );
        tempTotal += balance;
      }
    }

    setState(() {
      accountsWithBalances = tempBalances;
      totalBalance = tempTotal;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFDCE8F9), // Light blue background
      appBar: AppBar(
        backgroundColor: const Color(0xFF6495ED), // Cornflower blue header
        elevation: 0,
        title: const Text(
          'Account Overview',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: () async {
              await Navigator.pushNamed(context, "/settings");
              _refreshAccountList();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _refreshAccountList,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Total Balance Card
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.7),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Balance: ${totalBalance.toStringAsFixed(2)} €',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (accountsWithBalances.isEmpty)
                            const Center(
                              child: Padding(
                                padding: EdgeInsets.symmetric(vertical: 40),
                                child: Text(
                                  'No accounts saved yet',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey,
                                  ),
                                ),
                              ),
                            )
                          else
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: accountsWithBalances.length,
                              itemBuilder: (context, index) {
                                return AccountView(
                                  accountData: accountsWithBalances[index],
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => AccountDetails(
                                          initialAccountName:
                                              accountsWithBalances[index]
                                                  .account
                                                  .name,
                                        ),
                                      ),
                                    ).then((_) => _refreshAccountList());
                                  },
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
