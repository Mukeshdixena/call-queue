import 'package:flutter_test/flutter_test.dart';
import 'package:call_queue/models/contact.dart';
import 'package:call_queue/models/call_status.dart';

void main() {
  group('Contact Model & CallStatus Tests', () {
    test('Contact serialization toMap and fromMap works seamlessly', () {
      final now = DateTime.now();
      final contact = Contact(
        id: 'test-uuid-1',
        name: 'Rahul Sharma',
        phone: '+919876543210',
        status: CallStatus.pickedUp,
        notes: 'Interested in product demo next Tuesday',
        lastCalledAt: now,
        callCount: 2,
        importedAt: now,
        originalData: {
          'City': 'Mumbai',
          'Company': 'TechCorp',
        },
      );

      final map = contact.toMap();
      final restored = Contact.fromMap(map);

      expect(restored.id, contact.id);
      expect(restored.name, contact.name);
      expect(restored.phone, contact.phone);
      expect(restored.status, CallStatus.pickedUp);
      expect(restored.notes, contact.notes);
      expect(restored.callCount, 2);
      expect(restored.originalData['City'], 'Mumbai');
      expect(restored.originalData['Company'], 'TechCorp');
    });

    test('CallStatus fromString parses various case and name variations', () {
      expect(CallStatus.fromString('Pending'), CallStatus.pending);
      expect(CallStatus.fromString('pending'), CallStatus.pending);
      expect(CallStatus.fromString('Picked Up'), CallStatus.pickedUp);
      expect(CallStatus.fromString('pickedUp'), CallStatus.pickedUp);
      expect(CallStatus.fromString('No Answer'), CallStatus.noAnswer);
      expect(CallStatus.fromString('invalid_status'), CallStatus.pending);
    });

    test('CallStatus isProcessed property is true for finished call outcomes', () {
      expect(CallStatus.pending.isProcessed, isFalse);
      expect(CallStatus.calling.isProcessed, isFalse);
      expect(CallStatus.pickedUp.isProcessed, isTrue);
      expect(CallStatus.conversation.isProcessed, isTrue);
      expect(CallStatus.noAnswer.isProcessed, isTrue);
      expect(CallStatus.busy.isProcessed, isTrue);
      expect(CallStatus.rejected.isProcessed, isTrue);
      expect(CallStatus.failed.isProcessed, isTrue);
      expect(CallStatus.skipped.isProcessed, isTrue);
    });
  });
}
