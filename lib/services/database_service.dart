import 'package:hive_flutter/hive_flutter.dart';
import '../models/person.dart';
import '../models/transaction.dart';

class DatabaseService {
  static const String personBoxName = 'persons';
  static const String transactionBoxName = 'transactions';


  late Box<Person> _personBox;
  late Box<Transaction> _transactionBox;

  Box<Person> get personBox => _personBox;
  Box<Transaction> get transactionBox => _transactionBox;

  /// Initialize Hive and open boxes
  Future<void> init() async {
    await Hive.initFlutter();

    // Register adapters
    Hive.registerAdapter(PersonAdapter());
    Hive.registerAdapter(TransactionAdapter());

    // Open boxes
    _personBox = await Hive.openBox<Person>(personBoxName);
    _transactionBox = await Hive.openBox<Transaction>(transactionBoxName);
  }

  // ==================== PERSON OPERATIONS ====================

  /// Get all persons
  List<Person> getAllPersons() {
    return _personBox.values.toList();
  }

  /// Get person by ID
  Person? getPersonById(String id) {
    try {
      return _personBox.values.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }

  /// Add new person
  Future<void> addPerson(Person person) async {
    await _personBox.put(person.id, person);
  }

  /// Update person
  Future<void> updatePerson(Person person) async {
    await _personBox.put(person.id, person);
  }

  /// Delete person and all associated transactions (HARD DELETE)
  Future<void> deletePerson(String personId) async {
    print('🚨 DATABASE: Hard deleting person $personId and all transactions');
    
    // 1. Find all transactions for this person using ACTUAL Hive keys
    final boxMap = _transactionBox.toMap();
    final keysToDelete = <dynamic>[];
    
    for (final entry in boxMap.entries) {
      final transaction = entry.value;
      if (transaction.personId == personId) {
        keysToDelete.add(entry.key);
      }
    }
    
    // 2. Hard delete transactions
    if (keysToDelete.isNotEmpty) {
      print('🗑️ Deleting ${keysToDelete.length} transactions for person $personId');
      await _transactionBox.deleteAll(keysToDelete);
      
      // Force flush and compact to ensure physical removal
      await _transactionBox.flush();
      await _transactionBox.compact();
    }
    
    // 3. Delete the person
    await _personBox.delete(personId);
    print('✅ Person $personId deleted');
  }

  // ==================== TRANSACTION OPERATIONS ====================

  /// Get all transactions for a person
  List<Transaction> getTransactionsForPerson(String personId) {
    return _transactionBox.values
        .where((t) => t.personId == personId)
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date)); // Latest first
  }

  /// Add new transaction
  Future<void> addTransaction(Transaction transaction) async {
    await _transactionBox.put(transaction.id, transaction);
  }

  /// Update transaction
  Future<void> updateTransaction(Transaction transaction) async {
    await _transactionBox.put(transaction.id, transaction);
  }

  /// Delete transaction
  Future<void> deleteTransaction(String transactionId) async {
    await _transactionBox.delete(transactionId);
  }



  // ==================== HELPER METHODS ====================

  /// Calculate total balance for a person
  /// Positive = net amount given, Negative = net amount received
  double getPersonBalance(String personId) {
    final transactions = getTransactionsForPerson(personId);
    return transactions.fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get the last transaction date for a person
  DateTime? getLastTransactionDate(String personId) {
    final transactions = getTransactionsForPerson(personId);
    if (transactions.isEmpty) return null;
    return transactions.first.date; // Already sorted latest first
  }

  // ==================== HARD DELETE OPERATIONS ====================

  /// Delete all transactions for a given month and year (HARD DELETE)
  /// This permanently removes data from Hive
  /// Delete all transactions for a given month and year (HARD DELETE)
  /// This permanently removes data from Hive AND cleans up orphan persons
  Future<int> deleteTransactionsByMonthHard(int month, int year) async {
    final keysToDelete = <dynamic>[];
    final affectedPersonIds = <String>{};
    
    // 1. Find all transactions matching the month/year
    for (var i = 0; i < _transactionBox.length; i++) {
      final transaction = _transactionBox.getAt(i);
      if (transaction != null && 
          transaction.date.month == month && 
          transaction.date.year == year) {
        keysToDelete.add(_transactionBox.keyAt(i));
        affectedPersonIds.add(transaction.personId);
      }
    }

    // 2. Perform hard delete of transactions
    if (keysToDelete.isNotEmpty) {
      print('🗑️ Deleting ${keysToDelete.length} transactions for $month/$year');
      await _transactionBox.deleteAll(keysToDelete);
      await _transactionBox.flush();
      await _transactionBox.compact(); // Optimize storage
    }
    
    // 3. Check for orphan persons and delete them
    int deletedPersonsCount = 0;
    for (final personId in affectedPersonIds) {
      // Check if this person has ANY remaining transactions
      final remainingTransactions = _transactionBox.values
          .where((t) => t.personId == personId)
          .toList();
          
      if (remainingTransactions.isEmpty) {
        print('👤 Person $personId has no remaining transactions. Deleting...');
        await _personBox.delete(personId);
        deletedPersonsCount++;
      } else {
        print('👤 Person $personId has ${remainingTransactions.length} remaining transactions. Keeping.');
      }
    }
    
    if (deletedPersonsCount > 0) {
      await _personBox.flush();
      await _personBox.compact();
    }
    
    print('✅ Deleted ${keysToDelete.length} transactions and $deletedPersonsCount orphan persons');
    
    return keysToDelete.length;
  }
}
