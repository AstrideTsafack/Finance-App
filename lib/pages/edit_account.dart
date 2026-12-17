import 'package:flutter/material.dart';
import '../db.dart';

class EditAccountPage extends StatefulWidget {
  final String accountName; // old Name (Primary Key)

  const EditAccountPage({super.key, required this.accountName});

  @override
  State<EditAccountPage> createState() => _EditAccountPageState();
}

class _EditAccountPageState extends State<EditAccountPage> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _holderController = TextEditingController();
  final _balanceController = TextEditingController();

  late String _originalName;

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _originalName = widget.accountName;
    _loadAccount();
  }

  Future<void> _loadAccount() async {
    final acc = await DbProvider.instance.getAccount(widget.accountName);

    if (!mounted) return;

    if (acc == null) {
      await showOkPopup(context, title: 'Error', message: 'Account not found');
      Navigator.pop(context, false);
      return;
    }

    _nameController.text = acc.name;
    _holderController.text = acc.holder;
    _balanceController.text = "${acc.initialBalance.toStringAsFixed(2)} €";

    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _holderController.dispose();
    _balanceController.dispose();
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

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final newName = _nameController.text.trim();
    final newHolder = _holderController.text.trim();

    setState(() => _saving = true);

    if (newName != _originalName) {
      final existing = await DbProvider.instance.getAccount(newName);
      if (!mounted) return;

      if (existing != null) {
        setState(() => _saving = false);
        await showOkPopup(
          context,
          title: 'Error',
          message: 'Account Name already exist, please chose a new one.',
        );
        return;
      }
    }

    final originalAcc = await DbProvider.instance.getAccount(_originalName);
    if (originalAcc == null) return;

    final updated = Account(
      name: newName,
      holder: newHolder,
      initialBalance: originalAcc.initialBalance,
      isDefault: originalAcc.isDefault,
    );

    final ok = await DbProvider.instance.updateAccountByName(
      _originalName,
      updated,
    );

    if (!mounted) return;
    setState(() => _saving = false);

    if (!ok) {
      await showOkPopup(
        context,
        title: 'Edit account',
        message: 'Changes could not be saved.',
      );
      return;
    }

    await showOkPopup(
      context,
      title: 'Success',
      message: 'Account updated successfully',
    );

    Navigator.pop(context, true);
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
          'Edit account',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(24),
                children: [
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
                        if (value.isEmpty) return 'Please enter the name.';
                        if (value.length < 3) return 'The name is too short.';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'should be unique.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),

                  const SizedBox(height: 24),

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

                  _buildInputLabel('Balance'),
                  const SizedBox(height: 8),
                  _buildCard(
                    child: TextFormField(
                      controller: _balanceController,
                      enabled: false,
                      style: const TextStyle(color: Colors.grey),
                      decoration: const InputDecoration(
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'can not be change.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),

                  const SizedBox(height: 40),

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
                      onPressed: _saving ? null : _save,
                      child: _saving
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
