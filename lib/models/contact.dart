import 'dart:convert';
import 'call_status.dart';

class Contact {
  final String id;
  final String name;
  final String phone;
  final CallStatus status;
  final String notes;
  final DateTime? lastCalledAt;
  final int callCount;
  final DateTime importedAt;
  final Map<String, dynamic> originalData;

  const Contact({
    required this.id,
    required this.name,
    required this.phone,
    this.status = CallStatus.pending,
    this.notes = '',
    this.lastCalledAt,
    this.callCount = 0,
    required this.importedAt,
    this.originalData = const {},
  });

  Contact copyWith({
    String? id,
    String? name,
    String? phone,
    CallStatus? status,
    String? notes,
    DateTime? lastCalledAt,
    int? callCount,
    DateTime? importedAt,
    Map<String, dynamic>? originalData,
  }) {
    return Contact(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      status: status ?? this.status,
      notes: notes ?? this.notes,
      lastCalledAt: lastCalledAt ?? this.lastCalledAt,
      callCount: callCount ?? this.callCount,
      importedAt: importedAt ?? this.importedAt,
      originalData: originalData ?? this.originalData,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'status': status.label,
      'notes': notes,
      'last_called_at': lastCalledAt?.toIso8601String(),
      'call_count': callCount,
      'imported_at': importedAt.toIso8601String(),
      'original_data': jsonEncode(originalData),
    };
  }

  factory Contact.fromMap(Map<String, dynamic> map) {
    Map<String, dynamic> parsedOriginalData = {};
    if (map['original_data'] != null && map['original_data'] is String) {
      try {
        parsedOriginalData = Map<String, dynamic>.from(
          jsonDecode(map['original_data'] as String),
        );
      } catch (_) {
        parsedOriginalData = {};
      }
    } else if (map['original_data'] is Map) {
      parsedOriginalData = Map<String, dynamic>.from(map['original_data']);
    }

    return Contact(
      id: map['id'] as String,
      name: (map['name'] as String?)?.trim() ?? '',
      phone: (map['phone'] as String?)?.trim() ?? '',
      status: CallStatus.fromString(map['status'] as String?),
      notes: (map['notes'] as String?) ?? '',
      lastCalledAt: map['last_called_at'] != null
          ? DateTime.tryParse(map['last_called_at'] as String)
          : null,
      callCount: (map['call_count'] as num?)?.toInt() ?? 0,
      importedAt: map['imported_at'] != null
          ? (DateTime.tryParse(map['imported_at'] as String) ?? DateTime.now())
          : DateTime.now(),
      originalData: parsedOriginalData,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Contact &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
