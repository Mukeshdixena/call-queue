import 'package:flutter/material.dart';
import '../models/contact.dart';
import '../models/call_status.dart';
import '../repositories/contact_repository.dart';
import '../services/phone_call_service.dart';

class QueueProvider extends ChangeNotifier {
  final ContactRepository _repository;

  QueueProvider({ContactRepository? repository})
      : _repository = repository ?? SqliteContactRepository();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  List<Contact> _queue = [];
  List<Contact> get queue => _queue;

  int _currentIndex = 0;
  int get currentIndex => _currentIndex;

  Contact? get currentContact {
    if (_queue.isEmpty || _currentIndex < 0 || _currentIndex >= _queue.length) {
      return null;
    }
    return _queue[_currentIndex];
  }

  // Filtered contacts for the contacts screen
  List<Contact> _allContacts = [];
  List<Contact> get allContacts => _allContacts;

  List<Contact> _historyContacts = [];
  List<Contact> get historyContacts => _historyContacts;

  String _searchQuery = '';
  String get searchQuery => _searchQuery;

  CallStatus? _filterStatus;
  CallStatus? get filterStatus => _filterStatus;

  Map<String, int> _statusCounts = {};
  Map<String, int> get statusCounts => _statusCounts;

  int _totalContacts = 0;
  int get totalContacts => _totalContacts;

  int get processedContactsCount {
    int count = 0;
    for (final status in CallStatus.values) {
      if (status.isProcessed) {
        count += _statusCounts[status.label] ?? 0;
      }
    }
    return count;
  }

  int get pendingContactsCount => _statusCounts[CallStatus.pending.label] ?? 0;

  bool _isDialing = false;
  bool get isDialing => _isDialing;

  Future<void> initialize() async {
    await refreshAll();
  }

  Future<void> refreshAll() async {
    _isLoading = true;
    notifyListeners();

    try {
      _queue = await _repository.getQueue();
      _allContacts = await _repository.getAllContacts(
        query: _searchQuery,
        filterStatus: _filterStatus,
      );
      _historyContacts = await _repository.getHistory();
      _statusCounts = await _repository.getStatusCounts();
      _totalContacts = await _repository.getTotalCount();

      // Ensure valid current index
      if (_queue.isEmpty) {
        _currentIndex = 0;
      } else if (_currentIndex >= _queue.length) {
        _currentIndex = _queue.length - 1;
      }
    } catch (e) {
      debugPrint('Error refreshing queue: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    _refreshFilteredContacts();
  }

  void setFilterStatus(CallStatus? status) {
    _filterStatus = status;
    _refreshFilteredContacts();
  }

  Future<void> _refreshFilteredContacts() async {
    try {
      _allContacts = await _repository.getAllContacts(
        query: _searchQuery,
        filterStatus: _filterStatus,
      );
      notifyListeners();
    } catch (e) {
      debugPrint('Error filtering contacts: $e');
    }
  }

  void selectContact(Contact contact) {
    final index = _queue.indexWhere((c) => c.id == contact.id);
    if (index != -1) {
      _currentIndex = index;
      notifyListeners();
    }
  }

  void nextContact() {
    if (_currentIndex < _queue.length - 1) {
      _currentIndex++;
      notifyListeners();
    }
  }

  void previousContact() {
    if (_currentIndex > 0) {
      _currentIndex--;
      notifyListeners();
    }
  }

  void jumpToIndex(int index) {
    if (index >= 0 && index < _queue.length) {
      _currentIndex = index;
      notifyListeners();
    }
  }

  /// Initiates call to the specified contact: sets state to Calling, updates timestamp, and launches dialer.
  Future<PhoneCallResult> makeCall(Contact contact) async {
    _isDialing = true;
    notifyListeners();

    try {
      final result = await PhoneCallService.makeCall(contact.phone);

      if (result.success) {
        final updated = contact.copyWith(
          status: CallStatus.calling,
          lastCalledAt: DateTime.now(),
        );
        await _repository.updateContact(updated);
        await refreshAll();
      }

      return result;
    } finally {
      _isDialing = false;
      notifyListeners();
    }
  }

  /// Saves the outcome of a call and auto-shifts to the next Pending contact.
  Future<void> saveCallOutcome({
    required Contact contact,
    required CallStatus outcome,
    required String notes,
  }) async {
    final updated = contact.copyWith(
      status: outcome,
      notes: notes.trim(),
      lastCalledAt: DateTime.now(),
      callCount: contact.callCount + 1,
    );

    await _repository.updateContact(updated);
    await refreshAll();

    // Automatically navigate to the next Pending contact
    _selectNextPending();
  }

  void _selectNextPending() {
    if (_queue.isEmpty) return;

    // First look after current index
    int nextPendingIdx = -1;
    for (int i = _currentIndex; i < _queue.length; i++) {
      if (_queue[i].status == CallStatus.pending) {
        nextPendingIdx = i;
        break;
      }
    }

    // If not found, look from beginning
    if (nextPendingIdx == -1) {
      for (int i = 0; i < _currentIndex; i++) {
        if (_queue[i].status == CallStatus.pending) {
          nextPendingIdx = i;
          break;
        }
      }
    }

    if (nextPendingIdx != -1) {
      _currentIndex = nextPendingIdx;
      notifyListeners();
    }
  }

  Future<void> importContacts(List<Contact> contacts) async {
    _isLoading = true;
    notifyListeners();

    try {
      await _repository.saveContactsBatch(contacts);
      _currentIndex = 0;
      await refreshAll();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> updateSingleContact(Contact contact) async {
    await _repository.updateContact(contact);
    await refreshAll();
  }

  Future<void> deleteSingleContact(String id) async {
    await _repository.deleteContact(id);
    await refreshAll();
  }

  Future<void> deleteAllData() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _repository.deleteAll();
      _queue = [];
      _allContacts = [];
      _historyContacts = [];
      _statusCounts = {};
      _totalContacts = 0;
      _currentIndex = 0;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> resetAllHistory() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _repository.resetAllHistory();
      _currentIndex = 0;
      await refreshAll();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
