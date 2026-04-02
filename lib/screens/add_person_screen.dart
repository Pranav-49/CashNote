import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/app_provider.dart';
import '../services/contact_service.dart';
import '../services/database_service.dart';
import '../widgets/person_autocomplete.dart';

class AddPersonScreen extends StatefulWidget {
  const AddPersonScreen({super.key});

  @override
  State<AddPersonScreen> createState() => _AddPersonScreenState();
}

class _AddPersonScreenState extends State<AddPersonScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  bool _isReceived = true; // true = receiving money (+), false = giving money (-)
  bool _isLoading = false;
  String? _selectedPhoneNumber; // Store phone number from selected contact
  bool _isFromContacts = false; // Track if person was selected from phone contacts
  String? _selectedExistingPersonId; // Track if existing app person was selected

  // Services
  late final ContactService _contactService;
  late final DatabaseService _databaseService;

  @override
  void initState() {
    super.initState();
    _contactService = ContactService();
    _databaseService = context.read<AppProvider>().databaseService;
  }

  @override
  void dispose() {
    _nameController.dispose();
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

      final provider = context.read<AppProvider>();
      
      // If an existing person was selected, add transaction to them
      if (_selectedExistingPersonId != null) {
        await provider.addTransaction(
          personId: _selectedExistingPersonId!,
          amount: finalAmount,
          date: _selectedDate,
          note: note,
        );
      } else {
        // Create new person with initial transaction
        await provider.addPerson(
          name: _nameController.text.trim(),
          initialAmount: finalAmount,
          date: _selectedDate,
          note: note,
          phoneNumber: _selectedPhoneNumber,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('व्यक्ती यशस्वीरित्या जोडली!'),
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
        title: const Text('व्यक्ती जोडा'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Person Name with Autocomplete
            PersonAutocomplete(
              controller: _nameController,
              databaseService: _databaseService,
              contactService: _contactService,
              onSelected: (name, phoneNumber, isFromContacts, existingPersonId) {
                setState(() {
                  _selectedPhoneNumber = phoneNumber;
                  _isFromContacts = isFromContacts;
                  _selectedExistingPersonId = existingPersonId;
                });
              },
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'कृपया नाव प्रविष्ट करा';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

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
                          padding: const EdgeInsets.symmetric(vertical: 12),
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
                          padding: const EdgeInsets.symmetric(vertical: 12),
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

            const SizedBox(height: 20),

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
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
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
                    : const Text(
                        'जतन करा',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
