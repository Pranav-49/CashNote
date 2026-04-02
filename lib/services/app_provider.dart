import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import '../models/person.dart';
import '../models/transaction.dart';
import 'database_service.dart';

/// Data class to hold person with calculated fields
class PersonWithDetails {
  final Person person;
  final double balance;
  final DateTime? lastTransactionDate;

  PersonWithDetails({
    required this.person,
    required this.balance,
    this.lastTransactionDate,
  });
}

/// Data class for monthly person summary
class MonthlyPersonSummary {
  final Person person;
  final double totalReceived; // Positive amounts (money from person to user)
  final double totalGiven; // Negative amounts (money from user to person)
  final int transactionCount;

  MonthlyPersonSummary({
    required this.person,
    required this.totalReceived,
    required this.totalGiven,
    required this.transactionCount,
  });

  double get netBalance => totalReceived - totalGiven;
}

class AppProvider extends ChangeNotifier {
  final DatabaseService _db;
  final Uuid _uuid = const Uuid();

  // SINGLE SOURCE OF TRUTH for all transactions
  List<Transaction> _allTransactions = [];
  
  List<PersonWithDetails> _persons = [];
  String _searchQuery = '';

  // Monthly report state
  int _selectedMonth = DateTime.now().month;
  int _selectedYear = DateTime.now().year;
  DateTime? _selectedFilterDate; // Date filter within month
  
  AppProvider(this._db) {
    _loadPersons();
  }

  // ==================== GETTERS ====================

  /// Expose database service for direct access (e.g., for contact service)
  DatabaseService get databaseService => _db;

  List<PersonWithDetails> get persons {
    if (_searchQuery.isEmpty) {
      return _persons;
    }
    return _persons
        .where((p) =>
            p.person.name.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  String get searchQuery => _searchQuery;

  // ==================== SEARCH ====================

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  // ==================== LOAD DATA ====================

  /// Load all transactions from Hive into memory cache
  /// THIS IS THE ONLY METHOD THAT READS FROM HIVE
  void _loadTransactions() {
    print('🔄 Loading transactions from Hive...');
    
    // Load ALL transactions from Hive - SINGLE SOURCE OF TRUTH
    _allTransactions = _db.transactionBox.values.toList();
    
    // Sort by date DESC (latest first)
    _allTransactions.sort((a, b) => b.date.compareTo(a.date));
    
    print('✅ Loaded ${_allTransactions.length} transactions from Hive');
  }

  /// Calculate balance for a person using cached transactions
  double _calculatePersonBalance(String personId) {
    final personTransactions = _allTransactions
        .where((t) => t.personId == personId)
        .toList();
    return personTransactions.fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get last transaction date for a person using cached transactions
  DateTime? _getLastTransactionDate(String personId) {
    final personTransactions = _allTransactions
        .where((t) => t.personId == personId)
        .toList();
    if (personTransactions.isEmpty) return null;
    return personTransactions.first.date; // Already sorted latest first
  }

  Future<void> _loadPersons() async {
    print('🔄 Reloading person data...');
    
    // CRITICAL: Load transactions from Hive FIRST
    _loadTransactions();
    
    // Then build persons list using cached transaction data
    final allPersons = _db.getAllPersons();
    _persons = allPersons.map((person) {
      return PersonWithDetails(
        person: person,
        balance: _calculatePersonBalance(person.id),
        lastTransactionDate: _getLastTransactionDate(person.id),
      );
    }).toList();

    // Sort by last transaction date (latest first), nulls at end
    _persons.sort((a, b) {
      if (a.lastTransactionDate == null && b.lastTransactionDate == null) {
        return 0;
      }
      if (a.lastTransactionDate == null) return 1;
      if (b.lastTransactionDate == null) return -1;
      return b.lastTransactionDate!.compareTo(a.lastTransactionDate!);
    });

    print('✅ Loaded ${_persons.length} persons');
    notifyListeners();
  }

  void refresh() {
    _loadPersons();
  }

  // ==================== PERSON OPERATIONS ====================

  /// Add a new person with initial transaction
  Future<void> addPerson({
    required String name,
    required double initialAmount,
    required DateTime date,
    String? note,
    String? phoneNumber,
  }) async {
    final personId = _uuid.v4();

    // Create person with optional phone number
    final person = Person(id: personId, name: name, phoneNumber: phoneNumber);
    await _db.addPerson(person);

    // Create initial transaction
    final transaction = Transaction(
      id: _uuid.v4(),
      personId: personId,
      amount: initialAmount,
      date: date,
      note: note,
    );
    await _db.addTransaction(transaction);

    _loadPersons();
  }

  /// Update person name
  Future<void> updatePerson(String personId, String newName) async {
    final person = _db.getPersonById(personId);
    if (person != null) {
      person.name = newName;
      await _db.updatePerson(person);
      _loadPersons();
    }
  }

  /// Delete person and all their transactions (HARD DELETE)
  Future<void> deletePerson(String personId) async {
    print('🚨 PROVIDER: Deleting person $personId');
    await _db.deletePerson(personId);
    
    // Reload everything to ensure UI is in sync
    await _loadPersons();
    
    notifyListeners();
  }



  // ==================== TRANSACTION OPERATIONS ====================

  /// Get transactions for a person (from cached state)
  List<Transaction> getTransactionsForPerson(String personId) {
    return _allTransactions
        .where((t) => t.personId == personId)
        .toList();
  }

  /// Get balance for a person (from cached state)
  double getPersonBalance(String personId) {
    return _calculatePersonBalance(personId);
  }

  /// Get person by ID
  Person? getPersonById(String personId) {
    return _db.getPersonById(personId);
  }

  /// Add new transaction
  Future<void> addTransaction({
    required String personId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final transaction = Transaction(
      id: _uuid.v4(),
      personId: personId,
      amount: amount,
      date: date,
      note: note,
    );
    await _db.addTransaction(transaction);
    _loadPersons();
  }

  /// Update transaction
  Future<void> updateTransaction({
    required String transactionId,
    required String personId,
    required double amount,
    required DateTime date,
    String? note,
  }) async {
    final transaction = Transaction(
      id: transactionId,
      personId: personId,
      amount: amount,
      date: date,
      note: note,
    );
    await _db.updateTransaction(transaction);
    _loadPersons();
  }

  /// Delete transaction
  Future<void> deleteTransaction(String transactionId) async {
    await _db.deleteTransaction(transactionId);
    _loadPersons();
  }

  // ==================== MONTHLY REPORT ====================

  int get selectedMonth => _selectedMonth;
  int get selectedYear => _selectedYear;
  DateTime? get selectedFilterDate => _selectedFilterDate;

  /// Set date filter for monthly report
  void setFilterDate(DateTime? date) {
    _selectedFilterDate = date;
    notifyListeners();
  }

  /// Clear date filter
  void clearFilterDate() {
    _selectedFilterDate = null;
    notifyListeners();
  }

  /// Set selected month and year for monthly report
  void setSelectedMonth(int month, int year) {
    _selectedMonth = month;
    _selectedYear = year;
    notifyListeners();
  }

  /// Navigate to previous month
  void goToPreviousMonth() {
    if (_selectedMonth == 1) {
      _selectedMonth = 12;
      _selectedYear--;
    } else {
      _selectedMonth--;
    }
    _selectedFilterDate = null; // Clear date filter when changing month
    notifyListeners();
  }

  /// Navigate to next month
  void goToNextMonth() {
    if (_selectedMonth == 12) {
      _selectedMonth = 1;
      _selectedYear++;
    } else {
      _selectedMonth++;
    }
    _selectedFilterDate = null; // Clear date filter when changing month
    notifyListeners();
  }

  /// Get all transactions for the selected month (from cached state)
  List<Transaction> getMonthlyTransactions() {
    // Use CACHED transactions, not direct Hive read
    return _allTransactions.where((t) {
      final matchesMonth = t.date.month == _selectedMonth && t.date.year == _selectedYear;
      if (!matchesMonth) return false;
      
      // Apply date filter if set
      if (_selectedFilterDate != null) {
        return t.date.day == _selectedFilterDate!.day;
      }
      return true;
    }).toList();
    // No need to sort - _allTransactions is already sorted
  }

  /// Get transactions for a specific person in the selected month
  List<Transaction> getMonthlyTransactionsForPerson(String personId) {
    return getMonthlyTransactions()
        .where((t) => t.personId == personId)
        .toList();
  }

  /// Get total received for selected month (sum of positive amounts)
  double getMonthlyTotalReceived() {
    final transactions = getMonthlyTransactions();
    return transactions
        .where((t) => t.amount > 0)
        .fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get total given for selected month (sum of negative amounts, returned as positive)
  double getMonthlyTotalGiven() {
    final transactions = getMonthlyTransactions();
    return transactions
        .where((t) => t.amount < 0)
        .fold(0.0, (sum, t) => sum + t.amount.abs());
  }

  /// Get net balance for selected month
  double getMonthlyNetBalance() {
    final transactions = getMonthlyTransactions();
    return transactions.fold(0.0, (sum, t) => sum + t.amount);
  }

  /// Get person summaries for selected month
  List<MonthlyPersonSummary> getMonthlyPersonSummaries() {
    final monthlyTransactions = getMonthlyTransactions();
    final personIds = monthlyTransactions.map((t) => t.personId).toSet();

    final summaries = <MonthlyPersonSummary>[];

    for (final personId in personIds) {
      final person = _db.getPersonById(personId);
      if (person == null) continue;

      final personTransactions =
          monthlyTransactions.where((t) => t.personId == personId).toList();

      final totalReceived = personTransactions
          .where((t) => t.amount > 0)
          .fold(0.0, (sum, t) => sum + t.amount);

      final totalGiven = personTransactions
          .where((t) => t.amount < 0)
          .fold(0.0, (sum, t) => sum + t.amount.abs());

      summaries.add(MonthlyPersonSummary(
        person: person,
        totalReceived: totalReceived,
        totalGiven: totalGiven,
        transactionCount: personTransactions.length,
      ));
    }

    // Sort by total transaction amount (highest first)
    summaries.sort((a, b) =>
        (b.totalGiven + b.totalReceived).compareTo(a.totalGiven + a.totalReceived));

    return summaries;
  }

  /// Delete monthly report (HARD DELETE)
  /// This permanently deletes all transactions for the selected month/year
  Future<void> deleteMonthlyReport() async {
    print('🚨 PROVIDER: HARD DELETING monthly report for month=$_selectedMonth, year=$_selectedYear');
    
    // Perform HARD DELETE in Hive
    final count = await _db.deleteTransactionsByMonthHard(_selectedMonth, _selectedYear);
    
    print('✅ Deleted $count transactions permanently');
    
    // Clear filters
    _selectedFilterDate = null;
    
    // Reload EVERYTHING to ensure UI is in sync
    await _loadPersons();
    
    notifyListeners();
  }
}
