import 'package:flutter/material.dart';
import '../db.dart';

class AddAccountPage extends StatefulWidget {
  const AddAccountPage({super.key, this.onAccountCreated});

  final VoidCallback? onAccountCreated;

  @override
  State<AddAccountPage> createState() => _AddAccountPageState();
}

class _AddAccountPageState extends State<AddAccountPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _holderController = TextEditingController();
  final _initialBalanceController = TextEditingController();

  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _holderController.dispose();
    _initialBalanceController.dispose();
    super.dispose();
  }

  Future<void> showOkPopup(
    BuildContext context, {
    required String title,
    required String message,
  }) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void resetState() {
    setState(() {
      _nameController.clear();
      _holderController.clear();
      _initialBalanceController.clear();
    });
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final holder = _holderController.text.trim();
    final balance = double.parse(_initialBalanceController.text.trim());

    setState(() => _isSaving = true);

    final ok = await DbProvider.instance.addAccount(
      Account(name: name, holder: holder, initialBalance: balance),
    );

    if (!mounted) return;
    setState(() => _isSaving = false);

    if (!ok) {
      await showOkPopup(
        context,
        title: 'Add Account',
        message:
            'Account could not be created (The Account name is already present).',
      );
      return;
    }

    await showOkPopup(
      context,
      title: 'Add Account',
      message: 'Account was created successfully.',
    );

    if (!mounted) return;
    Navigator.pop(context, true);
    widget.onAccountCreated?.call();
  }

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
          'Add Account',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline, color: Colors.pinkAccent),
            onPressed: resetState,
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // Account name
            _buildInputLabel('Account name'),
            const SizedBox(height: 8),
            _buildCard(
              child: TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Please enter a name.';
                  if (value.length < 3) return 'The name is too short.';
                  return null;
                },
              ),
            ),

            const SizedBox(height: 24),

            // Holder
            _buildInputLabel('Holder'),
            const SizedBox(height: 8),
            _buildCard(
              child: TextFormField(
                controller: _holderController,
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Please enter the holder.';
                  return null;
                },
              ),
            ),

            const SizedBox(height: 24),

            // Balance
            _buildInputLabel('Balance'),
            const SizedBox(height: 8),
            _buildCard(
              child: TextFormField(
                controller: _initialBalanceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  suffixText: '€',
                ),
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (value.isEmpty) return 'Please enter initial balance.';
                  if (double.tryParse(value) == null)
                    return 'Please enter a valid amount.';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'can not be change.', // Matching design text even for add page
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),

            const SizedBox(height: 40),

            // Save Button
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2196F3),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                ),
                onPressed: _isSaving ? null : _save,
                child: _isSaving
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text(
                        'Save',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInputLabel(String label) {
    return Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        color: Colors.grey,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: child,
    );
  }
}
