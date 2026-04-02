import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../models/transaction.dart';
import '../services/app_provider.dart';

class AddEditTransactionScreen extends StatefulWidget {
  final String personId;
  final Transaction? transaction; // If null, we're adding a new transaction

  const AddEditTransactionScreen({
    super.key,
    required this.personId,
    this.transaction,
  });

  @override
  State<AddEditTransactionScreen> createState() =>
      _AddEditTransactionScreenState();
}

class _AddEditTransactionScreenState extends State<AddEditTransactionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isReceived = true; // true = receiving money (+), false = giving money (-)
  bool _isLoading = false;

  bool get isEditing => widget.transaction != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      final transaction = widget.transaction!;
      _amountController.text = transaction.amount.abs().toString();
      _noteController.text = transaction.note ?? '';
      _selectedDate = transaction.date;
      // Positive = received, Negative = given
      _isReceived = transaction.amount >= 0;
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final amount = double.parse(_amountController.text);
      // Received = positive, Given = negative
      final finalAmount = _isReceived ? amount : -amount;
      final note = _noteController.text.trim().isEmpty
          ? null
          : _noteController.text.trim();

      if (isEditing) {
        await context.read<AppProvider>().updateTransaction(
              transactionId: widget.transaction!.id,
              personId: widget.personId,
              amount: finalAmount,
              date: _selectedDate,
              note: note,
            );
      } else {
        await context.read<AppProvider>().addTransaction(
              personId: widget.personId,
              amount: finalAmount,
              date: _selectedDate,
              note: note,
            );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isEditing
                ? 'व्यवहार यशस्वीरित्या अपडेट झाला!'
                : 'व्यवहार यशस्वीरित्या जोडला!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'व्यवहार संपादित करा' : 'व्यवहार जोडा'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Transaction Type Toggle
            Card(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    // Money Received (Positive - Green)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isReceived = true),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: _isReceived
                                ? Colors.green.withValues(alpha: 0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: _isReceived
                                ? Border.all(color: Colors.green, width: 2)
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.arrow_downward,
                                color: _isReceived
                                    ? Colors.green
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'येणे',
                                style: TextStyle(
                                  fontWeight: _isReceived
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: _isReceived
                                      ? Colors.green
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Money Given (Negative - Red)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _isReceived = false),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: !_isReceived
                                ? Colors.red.withValues(alpha: 0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: !_isReceived
                                ? Border.all(color: Colors.red, width: 2)
                                : null,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.arrow_upward,
                                color: !_isReceived
                                    ? Colors.red
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'देणे',
                                style: TextStyle(
                                  fontWeight: !_isReceived
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                  color: !_isReceived
                                      ? Colors.red
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Amount
            TextFormField(
              controller: _amountController,
              decoration: InputDecoration(
                labelText: 'रक्कम',
                hintText: 'रक्कम प्रविष्ट करा',
                prefixIcon: const Icon(Icons.currency_rupee),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: !isEditing,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'कृपया रक्कम प्रविष्ट करा';
                }
                final amount = double.tryParse(value);
                if (amount == null) {
                  return 'कृपया वैध संख्या टाका';
                }
                if (amount <= 0) {
                  return 'रक्कम ० पेक्षा जास्त असावी';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            // Date Picker
            InkWell(
              onTap: _selectDate,
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: 'तारीख',
                  prefixIcon: const Icon(Icons.calendar_today),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  DateFormat('dd MMMM yyyy').format(_selectedDate),
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Note (Optional)
            TextFormField(
              controller: _noteController,
              decoration: InputDecoration(
                labelText: 'कारण (वैकल्पिक)',
                hintText: 'व्यवहाराचे कारण प्रविष्ट करा (वैकल्पिक)',
                prefixIcon: const Icon(Icons.note),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 3,
            ),

            const SizedBox(height: 32),

            // Save Button
            SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        isEditing ? 'अपडेट करा' : 'जतन करा',
                        style: const TextStyle(fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
