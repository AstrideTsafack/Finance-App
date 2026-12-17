import 'package:flutter/material.dart';
import '../db.dart';
import 'add_account.dart';
import 'edit_account.dart';

class ManageAccountsPage extends StatefulWidget {
  const ManageAccountsPage({super.key});

  @override
  State<ManageAccountsPage> createState() => _ManageAccountsPageState();
}

class _ManageAccountsPageState extends State<ManageAccountsPage> {
  late Future<List<Account>> _accountsFuture;
  final Set<String> _selectedNames = {};

  @override
  void initState() {
    super.initState();
    _accountsFuture = _loadAccounts();
  }

  Future<List<Account>> _loadAccounts() async {
    final list = await DbProvider.instance.getAllAccounts();
    return list ?? <Account>[];
  }

  Future<void> _refresh() async {
    setState(() {
      _accountsFuture = _loadAccounts();
      _selectedNames.clear();
    });
  }

  void _toggleSelection(String accountName) {
    setState(() {
      if (_selectedNames.contains(accountName)) {
        _selectedNames.remove(accountName);
      } else {
        _selectedNames.add(accountName);
      }
    });
  }

  bool get _canEdit => _selectedNames.length == 1;

  bool get _canDelete => _selectedNames.isNotEmpty;

  @override
  Widget build(BuildContext context) {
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
          'Manage account',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.add_circle_outline,
              color: Colors.white,
              size: 28,
            ),
            onPressed: () async {
              final changed = await Navigator.push<bool>(
                context,
                MaterialPageRoute(builder: (context) => const AddAccountPage()),
              );
              if (changed == true) await _refresh();
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Account>>(
        future: _accountsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final accounts = snapshot.data ?? <Account>[];

          return Column(
            children: [
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(20),
                    itemCount: accounts.length,
                    itemBuilder: (context, index) {
                      final a = accounts[index];
                      final selected = _selectedNames.contains(a.name);

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: ListTile(
                          leading: Icon(
                            selected
                                ? Icons.radio_button_checked
                                : Icons.radio_button_unchecked,
                            color: selected ? Colors.blue : Colors.grey,
                          ),
                          title: Text(
                            'Name: ${a.name}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text('Holder: ${a.holder}'),
                          onTap: () => _toggleSelection(a.name),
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
                            ? () => _deleteSelected(accounts)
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
                        onPressed: _canEdit ? _editSelected : null,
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

  Future<void> _editSelected() async {
    final name = _selectedNames.first;
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => EditAccountPage(accountName: name),
      ),
    );
    if (changed == true) await _refresh();
  }

  Future<void> _deleteSelected(List<Account> accounts) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Erase Accounts?'),
        content: Text('Delete ${_selectedNames.length} account(s)?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Erase'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    for (final name in _selectedNames) {
      final acc = accounts.firstWhere((a) => a.name == name);
      await DbProvider.instance.deleteAccount(acc);
    }
    await _refresh();
  }
}
