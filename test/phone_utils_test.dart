import 'package:flutter_test/flutter_test.dart';
import 'package:call_queue/utils/phone_utils.dart';

void main() {
  group('PhoneUtils Tests', () {
    test('cleanForDialer removes spaces, dashes, parentheses and preserves country code', () {
      expect(PhoneUtils.cleanForDialer('+91 98765 43210'), '+919876543210');
      expect(PhoneUtils.cleanForDialer('+91-98765-43210'), '+919876543210');
      expect(PhoneUtils.cleanForDialer('+1 (555) 234-5678'), '+15552345678');
      expect(PhoneUtils.cleanForDialer('9876543210'), '9876543210');
      expect(PhoneUtils.cleanForDialer('  +91 98 76 54 32 10  '), '+919876543210');
      expect(PhoneUtils.cleanForDialer(''), '');
    });

    test('isValidPhoneNumber correctly identifies valid and invalid phone numbers', () {
      expect(PhoneUtils.isValidPhoneNumber('+919876543210'), isTrue);
      expect(PhoneUtils.isValidPhoneNumber('9876543210'), isTrue);
      expect(PhoneUtils.isValidPhoneNumber('+1 (800) 555-0199'), isTrue);
      expect(PhoneUtils.isValidPhoneNumber('123'), isFalse); // Too short
      expect(PhoneUtils.isValidPhoneNumber(''), isFalse);
      expect(PhoneUtils.isValidPhoneNumber(null), isFalse);
      expect(PhoneUtils.isValidPhoneNumber('abcdefgh'), isFalse);
    });

    test('normalizeForDuplicateDetection generates consistent matching keys', () {
      final key1 = PhoneUtils.normalizeForDuplicateDetection('+91 98765 43210');
      final key2 = PhoneUtils.normalizeForDuplicateDetection('+91-98765-43210');
      final key3 = PhoneUtils.normalizeForDuplicateDetection('+91 (987) 654-3210');

      expect(key1, key2);
      expect(key2, key3);
      expect(key1, '+919876543210');
    });

    test('formatDisplay formats 10-digit and international numbers legibly', () {
      expect(PhoneUtils.formatDisplay('9876543210'), '98765 43210');
      expect(PhoneUtils.formatDisplay('+919876543210'), '+91 98765 43210');
      expect(PhoneUtils.formatDisplay('+18005550199'), '+1 (800) 555-0199');
    });
  });
}
