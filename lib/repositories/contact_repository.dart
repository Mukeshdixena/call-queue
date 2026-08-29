import '../models/contact.dart';
import '../models/call_status.dart';
import '../database/local_database.dart';

abstract class ContactRepository {
  Future<void> saveContact(Contact contact);
  Future<void> saveContactsBatch(List<Contact> contacts);
  Future<void> updateContact(Contact contact);
  Future<void> deleteContact(String id);
  Future<Contact?> getContactById(String id);
  Future<List<Contact>> getAllContacts({String? query, CallStatus? filterStatus});
  Future<List<Contact>> getQueue();
  Future<Contact?> getNextPendingContact({String? excludeId});
  Future<List<Contact>> getHistory();
  Future<Map<String, int>> getStatusCounts();
  Future<int> getTotalCount();
  Future<void> deleteAll();
  Future<void> resetAllHistory();
}

class SqliteContactRepository implements ContactRepository {
  final LocalDatabase _db;

  SqliteContactRepository({LocalDatabase? db}) : _db = db ?? LocalDatabase.instance;

  @override
  Future<void> saveContact(Contact contact) async {
    await _db.insertContact(contact);
  }

  @override
  Future<void> saveContactsBatch(List<Contact> contacts) async {
    await _db.insertContactsBatch(contacts);
  }

  @override
  Future<void> updateContact(Contact contact) async {
    await _db.updateContact(contact);
  }

  @override
  Future<void> deleteContact(String id) async {
    await _db.deleteContact(id);
  }

  @override
  Future<Contact?> getContactById(String id) async {
    return await _db.getContactById(id);
  }

  @override
  Future<List<Contact>> getAllContacts({String? query, CallStatus? filterStatus}) async {
    return await _db.getAllContacts(query: query, filterStatus: filterStatus);
  }

  @override
  Future<List<Contact>> getQueue() async {
    return await _db.getQueueContacts();
  }

  @override
  Future<Contact?> getNextPendingContact({String? excludeId}) async {
    return await _db.getNextPendingContact(excludeId: excludeId);
  }

  @override
  Future<List<Contact>> getHistory() async {
    return await _db.getCallHistory();
  }

  @override
  Future<Map<String, int>> getStatusCounts() async {
    return await _db.getStatusCounts();
  }

  @override
  Future<int> getTotalCount() async {
    return await _db.getTotalContactsCount();
  }

  @override
  Future<void> deleteAll() async {
    await _db.deleteAllContacts();
  }

  @override
  Future<void> resetAllHistory() async {
    await _db.resetCallHistory();
  }
}
