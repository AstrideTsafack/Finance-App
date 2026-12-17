import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../db.dart';
import 'add.dart'; // Reuse emotions and expenseTypes maps

class EditingExpensePage extends StatefulWidget {
  final int expenseId;

  const EditingExpensePage({super.key, required this.expenseId});

  @override
  State<EditingExpensePage> createState() => _EditingExpensePageState();
}

class _EditingExpensePageState extends State<EditingExpensePage> {
  final db = DbProvider.instance;
  final _formKey = GlobalKey<FormState>();

  final nameField = TextEditingController();
  final expenseAmount = TextEditingController();

  String? selectedExpenseType;
  String selectedFrequency = "Never";
  String? selectedAcount;
  List<String>? accountList;
  Set<String> selectedEmotion = {};
  DateTime selectedDate = DateTime.now();
  bool isExpense = true;
  bool isImpulse = false;
  bool hasEnd = false;
  DateTime repeatUntil = DateTime.now();

  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final expense = await db.getExpense(widget.expenseId);
    final accounts = await db.getAllAccounts() ?? [];

    if (!mounted) return;

    if (expense == null) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: const Text('Expense not found.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      Navigator.pop(context);
      return;
    }

    setState(() {
      nameField.text = expense.title;
      isExpense = expense.amount < 0;
      expenseAmount.text = expense.amount.abs().toStringAsFixed(2);
      selectedDate = expense.date;
      selectedExpenseType = expense.type;
      selectedAcount = expense.accountName;
      selectedEmotion = {expense.emotion};
      isImpulse = expense.isImpulse;
      selectedFrequency = expense.repeatingIntervall;
      hasEnd = expense.repeatingTill.isNotEmpty;
      if (hasEnd) {
        repeatUntil = DateTime.parse(expense.repeatingTill);
      }
      accountList = accounts.map((account) => account.name).toList();
      _loading = false;
    });
  }

  @override
  void dispose() {
    nameField.dispose();
    expenseAmount.dispose();
    super.dispose();
  }

  Future<void> _selectDate(String selectInto) async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: selectInto == "selectedDate" ? selectedDate : repeatUntil,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (pickedDate == null) return;

    final TimeOfDay? pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(
        selectInto == "selectedDate" ? selectedDate : repeatUntil,
      ),
    );
    if (pickedTime == null) return;

    final DateTime pickedDateTime = pickedDate.copyWith(
      hour: pickedTime.hour,
      minute: pickedTime.minute,
    );

    setState(() {
      if (selectInto == "selectedDate") {
        selectedDate = pickedDateTime;
      } else {
        repeatUntil = pickedDateTime;
      }
    });
  }

  void saveExpense() async {
    if (!_formKey.currentState!.validate()) return;

    double amount = double.tryParse(expenseAmount.text) ?? 0.0;
    if (isExpense) {
      amount = -amount.abs();
    } else {
      amount = amount.abs();
    }

    final updatedExpense = Expense(
      id: widget.expenseId,
      title: nameField.text.trim(),
      type: isExpense ? selectedExpenseType! : "",
      isImpulse: isExpense ? isImpulse : false,
      date: selectedDate,
      amount: amount,
      accountName: selectedAcount!,
      emotion: isExpense ? selectedEmotion.first : "",
      repeatingFrom: '',
      repeatingTill: hasEnd ? repeatUntil.toIso8601String() : '',
      repeatingIntervall: selectedFrequency,
    );

    final success = await db.updateExpense(updatedExpense);

    if (!mounted) return;

    if (success) {
      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Success'),
          content: const Text('Expense updated successfully.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      Navigator.pop(context, true);
    } else {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Error'),
          content: const Text('Could not update expense.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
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
          'Edit expense',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: saveExpense,
        backgroundColor: const Color(0xFF2196F3),
        child: const Icon(Icons.save, color: Colors.white),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _formKey,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20.0,
                  vertical: 24.0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildCard(
                      child: TextFormField(
                        controller: nameField,
                        decoration: const InputDecoration(
                          hintText: 'Name',
                          border: InputBorder.none,
                        ),
                        validator: (v) => v?.trim().isEmpty ?? true
                            ? 'Please enter a name'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildToggleButton("Income", !isExpense),
                          _buildToggleButton("Expense", isExpense),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isExpense)
                      _buildCard(
                        child: DropdownButtonFormField<String>(
                          value: selectedExpenseType,
                          decoration: const InputDecoration(
                            labelText: 'Expense Type',
                            labelStyle: TextStyle(
                              color: Colors.grey,
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                            floatingLabelBehavior: FloatingLabelBehavior.always,
                          ),
                          icon: const Icon(Icons.chevron_right),
                          validator: (v) => (v == null || v.isEmpty)
                              ? "Please provide a type"
                              : null,
                          onChanged: (value) =>
                              setState(() => selectedExpenseType = value),
                          items: expenseTypes.entries
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.key,
                                  child: Text(e.value),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    if (isExpense) const SizedBox(height: 16),
                    _buildCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Selected Date',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(height: 4),
                          InkWell(
                            onTap: () => _selectDate("selectedDate"),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  DateFormat(
                                    'dd.MM.yyyy - HH:mm',
                                  ).format(selectedDate),
                                ),
                                const Icon(Icons.calendar_month_outlined),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCard(
                      child: TextFormField(
                        controller: expenseAmount,
                        decoration: const InputDecoration(
                          labelText: 'Amount',
                          labelStyle: TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                          suffixIcon: Icon(Icons.chevron_right),
                        ),
                        validator: (v) => v?.trim().isEmpty ?? true
                            ? 'Please enter an amount'
                            : null,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCard(
                      child: DropdownButtonFormField<String>(
                        value: selectedAcount,
                        decoration: const InputDecoration(
                          labelText: 'Account',
                          labelStyle: TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Please select an account'
                            : null,
                        items: (accountList ?? [])
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                        onChanged: (value) =>
                            setState(() => selectedAcount = value),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (isExpense)
                      _buildCard(
                        child: Row(
                          children: emotions.entries.map((entry) {
                            bool isSelected = selectedEmotion.contains(
                              entry.key,
                            );
                            return Expanded(
                              child: InkWell(
                                onTap: () => setState(
                                  () => selectedEmotion = {entry.key},
                                ),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFFE3F2FD)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Column(
                                    children: [
                                      if (isSelected)
                                        const Icon(
                                          Icons.check,
                                          size: 12,
                                          color: Colors.blue,
                                        ),
                                      Text(
                                        entry.value,
                                        style: const TextStyle(fontSize: 24),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    if (isExpense) const SizedBox(height: 16),
                    if (isExpense)
                      Row(
                        children: [
                          Checkbox(
                            value: isImpulse,
                            activeColor: Colors.blue,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: (v) =>
                                setState(() => isImpulse = v ?? false),
                          ),
                          const Text("Impulse purchase"),
                        ],
                      ),
                    if (isExpense) const SizedBox(height: 16),
                    _buildCard(
                      child: DropdownButtonFormField<String>(
                        value: selectedFrequency,
                        decoration: const InputDecoration(
                          labelText: 'Repeating frequency',
                          labelStyle: TextStyle(
                            color: Colors.grey,
                            fontSize: 14,
                          ),
                          border: InputBorder.none,
                          floatingLabelBehavior: FloatingLabelBehavior.always,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Never',
                            child: Text('Never'),
                          ),
                          DropdownMenuItem(
                            value: 'Every Week',
                            child: Text('Every Week'),
                          ),
                          DropdownMenuItem(
                            value: 'Every Day',
                            child: Text('Every Day'),
                          ),
                          DropdownMenuItem(
                            value: 'Every Month',
                            child: Text('Every Month'),
                          ),
                          DropdownMenuItem(
                            value: 'Every Year',
                            child: Text('Every Year'),
                          ),
                        ],
                        onChanged: (value) => setState(
                          () => selectedFrequency = value ?? "Never",
                        ),
                      ),
                    ),
                    if (selectedFrequency != "Never") ...[
                      const SizedBox(height: 16),
                      _buildCard(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text("Has end date?"),
                            Switch(
                              value: hasEnd,
                              onChanged: (v) => setState(() => hasEnd = v),
                            ),
                          ],
                        ),
                      ),
                      if (hasEnd) ...[
                        const SizedBox(height: 16),
                        _buildCard(
                          child: InkWell(
                            onTap: () => _selectDate("repeatUntil"),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Repeat until: ${DateFormat('dd.MM.yyyy').format(repeatUntil)}",
                                ),
                                const Icon(Icons.edit_calendar),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 80),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
      child: child,
    );
  }

  Widget _buildToggleButton(String label, bool isSelected) {
    return InkWell(
      onTap: () => setState(() => isExpense = (label == "Expense")),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF2196F3) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
