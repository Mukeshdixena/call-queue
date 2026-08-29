import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/contact.dart';
import '../models/call_status.dart';

class LocalDatabase {
  static final LocalDatabase instance = LocalDatabase._init();
  static Database? _database;

  LocalDatabase._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('call_queue.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE contacts (
        id TEXT PRIMARY KEY,
        name TEXT,
        phone TEXT NOT NULL,
        status TEXT NOT NULL,
        notes TEXT,
        last_called_at TEXT,
        call_count INTEGER NOT NULL DEFAULT 0,
        imported_at TEXT NOT NULL,
        original_data TEXT
      )
    ''');

    await db.execute('CREATE INDEX idx_contacts_status ON contacts (status)');
    await db.execute('CREATE INDEX idx_contacts_phone ON contacts (phone)');
    await db.execute('CREATE INDEX idx_contacts_last_called ON contacts (last_called_at)');
  }

  // --- CRUD Operations ---

  Future<int> insertContact(Contact contact) async {
    final db = await database;
    return await db.insert(
      'contacts',
      contact.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> insertContactsBatch(List<Contact> contacts) async {
    final db = await database;
    final batch = db.batch();
    for (final contact in contacts) {
      batch.insert(
        'contacts',
        contact.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<int> updateContact(Contact contact) async {
    final db = await database;
    return await db.update(
      'contacts',
      contact.toMap(),
      where: 'id = ?',
      whereArgs: [contact.id],
    );
  }

  Future<int> deleteContact(String id) async {
    final db = await database;
    return await db.delete(
      'contacts',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<Contact?> getContactById(String id) async {
    final db = await database;
    final maps = await db.query(
      'contacts',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (maps.isNotEmpty) {
      return Contact.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Contact>> getAllContacts({String? query, CallStatus? filterStatus}) async {
    final db = await database;
    String whereClause = '';
    List<dynamic> whereArgs = [];

    List<String> conditions = [];

    if (query != null && query.trim().isNotEmpty) {
      final sanitized = query.trim();
      conditions.add('(name LIKE ? OR phone LIKE ?)');
      whereArgs.add('%$sanitized%');
      whereArgs.add('%$sanitized%');
    }

    if (filterStatus != null) {
      conditions.add('status = ?');
      whereArgs.add(filterStatus.label);
    }

    if (conditions.isNotEmpty) {
      whereClause = conditions.join(' AND ');
    }

    final maps = await db.query(
      'contacts',
      where: whereClause.isNotEmpty ? whereClause : null,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: "CASE WHEN status = 'Pending' THEN 0 ELSE 1 END, imported_at ASC, name ASC",
    );

    return maps.map((map) => Contact.fromMap(map)).toList();
  }

  Future<List<Contact>> getQueueContacts() async {
    final db = await database;
    // Orders pending contacts first, then calling, then remainder
    final maps = await db.query(
      'contacts',
      orderBy: "CASE WHEN status = 'Pending' THEN 0 WHEN status = 'Calling' THEN 1 ELSE 2 END, imported_at ASC",
    );
    return maps.map((map) => Contact.fromMap(map)).toList();
  }

  Future<Contact?> getNextPendingContact({String? excludeId}) async {
    final db = await database;
    String where = "status = 'Pending'";
    List<dynamic> whereArgs = [];

    if (excludeId != null) {
      where += " AND id != ?";
      whereArgs.add(excludeId);
    }

    final maps = await db.query(
      'contacts',
      where: where,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'imported_at ASC',
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return Contact.fromMap(maps.first);
    }
    return null;
  }

  Future<List<Contact>> getCallHistory() async {
    final db = await database;
    final maps = await db.query(
      'contacts',
      where: 'last_called_at IS NOT NULL AND call_count > 0',
      orderBy: 'last_called_at DESC',
    );
    return maps.map((map) => Contact.fromMap(map)).toList();
  }

  Future<Map<String, int>> getStatusCounts() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT status, COUNT(*) as count FROM contacts GROUP BY status',
    );

    final Map<String, int> counts = {};
    for (final status in CallStatus.values) {
      counts[status.label] = 0;
    }

    for (final row in result) {
      final statusStr = row['status'] as String?;
      final count = (row['count'] as num?)?.toInt() ?? 0;
      if (statusStr != null) {
        counts[statusStr] = count;
      }
    }

    return counts;
  }

  Future<int> getTotalContactsCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM contacts');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  Future<void> deleteAllContacts() async {
    final db = await database;
    await db.delete('contacts');
  }

  Future<void> resetCallHistory() async {
    final db = await database;
    await db.rawUpdate('''
      UPDATE contacts 
      SET status = 'Pending', notes = '', last_called_at = NULL, call_count = 0
    ''');
  }

  Future<void> close() async {
    final db = await database;
    await db.close();
    _database = null;
  }
}
