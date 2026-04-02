import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/app_provider.dart';
import '../services/contact_service.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/transaction_list_tile.dart';
import 'add_edit_transaction_screen.dart';

class PersonDetailScreen extends StatefulWidget {
  final String personId;

  const PersonDetailScreen({
    super.key,
    required this.personId,
  });

  @override
  State<PersonDetailScreen> createState() => _PersonDetailScreenState();
}

class _PersonDetailScreenState extends State<PersonDetailScreen> {
  final ContactService _contactService = ContactService();
  bool _isInContacts = false;
  bool _checkingContacts = false;

  @override
  void initState() {
    super.initState();
    _checkContactStatus();
  }

  Future<void> _checkContactStatus() async {
    final provider = context.read<AppProvider>();
    final person = provider.getPersonById(widget.personId);
    if (person == null) return;

    setState(() => _checkingContacts = true);

    try {
      final isInContacts = await _contactService.isInPhoneContacts(person.name);
      if (mounted) {
        setState(() {
          _isInContacts = isInContacts;
          _checkingContacts = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _checkingContacts = false);
      }
    }
  }

  Future<void> _callPerson(String phoneNumber) async {
    // Use 'dial' instead of 'tel' to avoid CALL_PHONE permission requirement
    // 'dial' opens the dialer with the number pre-filled, user presses call
    final uri = Uri.parse('tel:$phoneNumber');
    
    try {
      // Try to launch the dialer
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not open phone dialer. Please check your device settings.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening dialer: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _openWhatsApp(String phoneNumber) async {
    // 1. Clean phone number: Remove all non-digit characters
    final cleanNumber = phoneNumber.replaceAll(RegExp(r'[^\d]'), '');
    
    print('📱 Opening WhatsApp for cleaned number: $cleanNumber');
    
    // 2. Construct WhatsApp URI (PRIMARY)
    // Using whatsapp:// scheme which works better on Android
    final whatsappUri = Uri.parse('whatsapp://send?phone=$cleanNumber');
    
    // 3. Fallback URI (wa.me)
    final waUri = Uri.parse('https://wa.me/$cleanNumber');
    
    try {
      print('🔄 Attempting to launch WhatsApp with whatsapp:// scheme...');
      
      // 4. Try to launch WhatsApp directly (NO canLaunchUrl check)
      // On Android 11+, canLaunchUrl returns false even when WhatsApp is installed
      // So we just try to launch and handle the exception if it fails
      await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );
      
      print('✅ WhatsApp launched successfully');
    } catch (e) {
      print('❌ Primary launch failed: $e');
      print('🔄 Attempting fallback with https://wa.me/...');
      
      // 5. If primary fails, try fallback
      try {
        await launchUrl(
          waUri,
          mode: LaunchMode.externalApplication,
        );
        print('✅ WhatsApp launched via fallback');
      } catch (fallbackError) {
        print('❌ Fallback also failed: $fallbackError');
        
        // 6. Both methods failed - WhatsApp is likely not installed
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('WhatsApp is not installed on this device'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    }
  }

  Future<void> _addToContacts(String name, String? phoneNumber) async {
    try {
      // Create a new contact object
      final newContact = Contact(
        name: Name(first: name),
        phones: phoneNumber != null ? [Phone(phoneNumber)] : [],
      );

      // Open the native contact form to let user save/edit
      await FlutterContacts.openExternalInsert(newContact);

      // Refresh contact status after returning
      await _checkContactStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contact form opened'),
            backgroundColor: Colors.blue,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error opening contacts: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _editPersonName() async {
    final provider = context.read<AppProvider>();
    final person = provider.getPersonById(widget.personId);
    if (person == null) return;

    final controller = TextEditingController(text: person.name);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('नाव संपादित करा'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'व्यक्तीचे नाव',
            border: OutlineInputBorder(),
          ),
          textCapitalization: TextCapitalization.words,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('रद्द करा'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('जतन करा'),
          ),
        ],
      ),
    );

    if (result != null && result.trim().isNotEmpty) {
      await provider.updatePerson(widget.personId, result.trim());
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('नाव यशस्वीरित्या अपडेट झाले!'),
            backgroundColor: Colors.green,
          ),
        );
        // Refresh contact status after name change
        await _checkContactStatus();
      }
    }
  }

  Future<void> _deletePerson() async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'Delete Person',
      content:
          'Are you sure you want to delete this person? All transactions will be deleted.',
    );

    if (confirmed) {
      await context.read<AppProvider>().deletePerson(widget.personId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Person deleted successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _deleteTransaction(String transactionId) async {
    final confirmed = await ConfirmDialog.show(
      context: context,
      title: 'व्यवहार हटवा',
      content: 'तुम्हाला हा व्यवहार हटवायचा आहे का?',
    );

    if (confirmed) {
      await context.read<AppProvider>().deleteTransaction(transactionId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('व्यवहार यशस्वीरित्या हटवला!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Consumer<AppProvider>(
      builder: (context, provider, child) {
        final person = provider.getPersonById(widget.personId);
        if (person == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Person Details')),
            body: const Center(child: Text('Person not found')),
          );
        }

        final transactions = provider.getTransactionsForPerson(widget.personId);
        final balance = provider.getPersonBalance(widget.personId);
        // Positive = net received (green), Negative = net given (red)
        final isNetReceived = balance >= 0;
        final balanceColor = isNetReceived ? Colors.green : Colors.red;
        final balancePrefix = isNetReceived ? '+₹' : '-₹';

        return Scaffold(
          appBar: AppBar(
            title: Text(person.name),
            actions: () {
              // DEBUG: Print phone number status
              print('🔍 DEBUG: Person ${person.name} has phoneNumber: ${person.phoneNumber}');
              if (person.phoneNumber != null) {
                print('   ✅ phoneNumber is NOT null: "${person.phoneNumber}"');
                print('   ✅ After trim: "${person.phoneNumber!.trim()}"');
                print('   ✅ isEmpty check: ${person.phoneNumber!.trim().isEmpty}');
              } else {
                print('   ❌ phoneNumber is NULL');
              }
              
              return <Widget>[
                // WhatsApp button - Show ONLY if phone number exists
                if (person.phoneNumber != null && person.phoneNumber!.trim().isNotEmpty) ...[
                  () {
                    print('🟢 RENDERING WHATSAPP ICON FOR: ${person.phoneNumber}');
                    return IconButton(
                      icon: const Icon(Icons.chat, color: Colors.green),
                      tooltip: 'Chat on WhatsApp',
                      onPressed: () {
                        print('📱 WhatsApp button tapped for: ${person.phoneNumber}');
                        _openWhatsApp(person.phoneNumber!);
                      },
                    );
                  }(),
                ],

                // Call button - Show ONLY if phone number exists
                if (person.phoneNumber != null && person.phoneNumber!.trim().isNotEmpty)
                  IconButton(
                    icon: const Icon(Icons.phone, color: Colors.green),
                    tooltip: 'Call ${person.name}',
                    onPressed: () => _callPerson(person.phoneNumber!),
                  ),
                IconButton(
                  icon: const Icon(Icons.edit),
                  tooltip: 'Edit Name',
                  onPressed: _editPersonName,
                ),
                IconButton(
                  icon: const Icon(Icons.delete),
                  tooltip: 'Delete Person',
                  onPressed: _deletePerson,
                ),
              ];
            }(),
          ),
          body: Column(
            children: [
              // Balance Card
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isNetReceived
                        ? [Colors.green.shade400, Colors.green.shade700]
                        : [Colors.red.shade400, Colors.red.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: balanceColor.withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    const Text(
                      'Total Balance',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$balancePrefix${balance.abs().toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isNetReceived ? 'एकूण येणे' : 'एकूण देणे',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              // Contact Action Buttons
              // Show "Add to Contacts" ONLY if:
              // - Person is NOT in phone contacts AND
              // - Person does NOT have a phone number (meaning they weren't selected from contacts)
              if (!_isInContacts && !_checkingContacts && (person.phoneNumber == null || person.phoneNumber!.isEmpty))
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: OutlinedButton.icon(
                    onPressed: () => _addToContacts(person.name, person.phoneNumber),
                    icon: const Icon(Icons.person_add),
                    label: const Text('Add to Contacts'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.blue,
                      side: const BorderSide(color: Colors.blue, width: 1.5),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      backgroundColor: Colors.blue.withValues(alpha: 0.05),
                    ),
                  ),
                ),

              // Show "In your contacts" badge if person is in contacts OR has a phone number
              if ((_isInContacts || (person.phoneNumber != null && person.phoneNumber!.isNotEmpty)) && !_checkingContacts)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Icon(
                        _isInContacts ? Icons.check_circle : Icons.phone,
                        color: Colors.green,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _isInContacts ? 'In your contacts' : 'Phone: ${person.phoneNumber}',
                        style: TextStyle(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 8),

              // Transactions Header
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'व्यवहार',
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${transactions.length} total',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Transactions List
              Expanded(
                child: transactions.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.receipt_long,
                              size: 60,
                              color: theme.colorScheme.onSurfaceVariant
                                  .withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'कोणतेही व्यवहार उपलब्ध नाहीत',
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: transactions.length,
                        itemBuilder: (context, index) {
                          final transaction = transactions[index];
                          return TransactionListTile(
                            amount: transaction.amount,
                            date: transaction.date,
                            note: transaction.note,
                            onEdit: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      AddEditTransactionScreen(
                                    personId: widget.personId,
                                    transaction: transaction,
                                  ),
                                ),
                              );
                            },
                            onDelete: () =>
                                _deleteTransaction(transaction.id),
                          );
                        },
                      ),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AddEditTransactionScreen(
                    personId: widget.personId,
                  ),
                ),
              );
            },
            icon: const Icon(Icons.add),
            label: const Text('व्यवहार जोडा'),
          ),
        );
      },
    );
  }
}
