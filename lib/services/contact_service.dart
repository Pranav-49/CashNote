import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'database_service.dart';

/// Suggestion item for autocomplete - can be from app or contacts
class PersonSuggestion {
  final String name;
  final String? phoneNumber;
  final bool isFromContacts;
  final String? existingPersonId; // If from app, the person's ID

  PersonSuggestion({
    required this.name,
    this.phoneNumber,
    this.isFromContacts = false,
    this.existingPersonId,
  });

  /// Display subtitle for duplicate name handling
  String? get subtitle {
    if (isFromContacts && phoneNumber != null && phoneNumber!.isNotEmpty) {
      return phoneNumber;
    }
    if (!isFromContacts && existingPersonId != null) {
      return 'Existing';
    }
    return null;
  }
}

/// Service for contact integration features
class ContactService {
  bool _hasPermission = false;
  List<Contact> _cachedContacts = [];
  DateTime? _lastFetchTime;

  /// Check if contacts permission is granted
  Future<bool> checkPermission() async {
    final status = await Permission.contacts.status;
    _hasPermission = status.isGranted;
    return _hasPermission;
  }

  /// Request contacts permission
  Future<bool> requestPermission() async {
    final status = await Permission.contacts.request();
    _hasPermission = status.isGranted;
    return _hasPermission;
  }

  /// Fetch all contacts from phone
  /// Caches results for 5 minutes to avoid repeated reads
  Future<List<Contact>> fetchContacts() async {
    if (!_hasPermission) {
      final granted = await requestPermission();
      if (!granted) return [];
    }

    // Use cache if fresh (less than 5 minutes old)
    if (_cachedContacts.isNotEmpty && _lastFetchTime != null) {
      final age = DateTime.now().difference(_lastFetchTime!);
      if (age.inMinutes < 5) {
        return _cachedContacts;
      }
    }

    try {
      _cachedContacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
      );
      _lastFetchTime = DateTime.now();
      return _cachedContacts;
    } catch (e) {
      return [];
    }
  }

  /// Clear cached contacts (e.g., when permission changes)
  void clearCache() {
    _cachedContacts = [];
    _lastFetchTime = null;
  }

  /// Get combined suggestions from app persons and phone contacts
  Future<List<PersonSuggestion>> getSuggestions(
    String query,
    DatabaseService db,
  ) async {
    final suggestions = <PersonSuggestion>[];
    final queryLower = query.toLowerCase().trim();

    if (queryLower.isEmpty) return suggestions;

    // 1. Get matching persons from app
    final appPersons = db.getAllPersons();
    for (final person in appPersons) {
      if (person.name.toLowerCase().contains(queryLower)) {
        suggestions.add(PersonSuggestion(
          name: person.name,
          phoneNumber: person.phoneNumber,
          isFromContacts: false,
          existingPersonId: person.id,
        ));
      }
    }

    // 2. Get matching contacts from phone (if permission granted)
    final hasPermission = await checkPermission();
    if (hasPermission) {
      final contacts = await fetchContacts();
      for (final contact in contacts) {
        final displayName = contact.displayName;
        if (displayName.toLowerCase().contains(queryLower)) {
          // Get primary phone number
          String? phone;
          if (contact.phones.isNotEmpty) {
            phone = contact.phones.first.number;
          }

          // Avoid duplicates - check if this name+phone combo is already in app
          final isDuplicate = suggestions.any((s) =>
              s.name.toLowerCase() == displayName.toLowerCase() &&
              s.phoneNumber == phone);

          if (!isDuplicate) {
            suggestions.add(PersonSuggestion(
              name: displayName,
              phoneNumber: phone,
              isFromContacts: true,
            ));
          }
        }
      }
    }

    // Sort: app persons first, then contacts, both alphabetically
    suggestions.sort((a, b) {
      if (a.isFromContacts != b.isFromContacts) {
        return a.isFromContacts ? 1 : -1;
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    // Limit suggestions to avoid overwhelming UI
    return suggestions.take(10).toList();
  }

  /// Check if a person with given name exists in phone contacts
  Future<bool> isInPhoneContacts(String name) async {
    final hasPermission = await checkPermission();
    if (!hasPermission) return false;

    final contacts = await fetchContacts();
    return contacts.any(
      (c) => c.displayName.toLowerCase() == name.toLowerCase(),
    );
  }

  /// Find phone number for a contact by name
  Future<String?> findPhoneNumber(String name) async {
    final hasPermission = await checkPermission();
    if (!hasPermission) return null;

    final contacts = await fetchContacts();
    for (final contact in contacts) {
      if (contact.displayName.toLowerCase() == name.toLowerCase()) {
        if (contact.phones.isNotEmpty) {
          return contact.phones.first.number;
        }
      }
    }
    return null;
  }
}
