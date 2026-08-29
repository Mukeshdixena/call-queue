class PhoneUtils {
  /// Cleans the phone number for launching via phone dialer (tel: URI).
  /// Preserves country code (+) and digits, removes all spaces, hyphens, parentheses, and dots.
  static String cleanForDialer(String raw) {
    if (raw.isEmpty) return '';

    String cleaned = raw.trim();

    // Check if there is a leading +
    bool hasPlus = cleaned.startsWith('+');

    // Remove any character that is not a digit
    String digitsOnly = cleaned.replaceAll(RegExp(r'[^\d]'), '');

    if (digitsOnly.isEmpty) return '';

    return hasPlus ? '+$digitsOnly' : digitsOnly;
  }

  /// Normalizes phone number for duplicate detection.
  /// For instance: "+91 98765-43210" and "9876543210" or "09876543210".
  static String normalizeForDuplicateDetection(String raw) {
    String cleaned = cleanForDialer(raw);
    if (cleaned.isEmpty) return '';

    // If starts with +, keep + and digits
    if (cleaned.startsWith('+')) {
      return cleaned;
    }

    // Strip leading zeroes if length > 10
    if (cleaned.startsWith('0') && cleaned.length > 10) {
      cleaned = cleaned.replaceFirst(RegExp(r'^0+'), '');
    }

    return cleaned;
  }

  /// Checks if a string is a valid phone number candidate.
  /// Must contain between 4 and 18 digits.
  static bool isValidPhoneNumber(String? raw) {
    if (raw == null || raw.trim().isEmpty) return false;

    final cleaned = cleanForDialer(raw);
    final digits = cleaned.replaceAll(RegExp(r'[^\d]'), '');

    // Phone numbers globally range from 4 to 15 digits (ITU-T E.164)
    return digits.length >= 4 && digits.length <= 18;
  }

  /// Formats phone number for clean readable display in the UI.
  static String formatDisplay(String raw) {
    final cleaned = cleanForDialer(raw);
    if (cleaned.isEmpty) return raw;

    // If standard 10 digit number, e.g. 98765 43210
    if (cleaned.length == 10) {
      return '${cleaned.substring(0, 5)} ${cleaned.substring(5)}';
    }

    // If +91 with 10 digits: +91 98765 43210
    if (cleaned.startsWith('+91') && cleaned.length == 13) {
      return '+91 ${cleaned.substring(3, 8)} ${cleaned.substring(8)}';
    }

    // If +1 with 10 digits: +1 (800) 123-4567
    if (cleaned.startsWith('+1') && cleaned.length == 12) {
      return '+1 (${cleaned.substring(2, 5)}) ${cleaned.substring(5, 8)}-${cleaned.substring(8)}';
    }

    return cleaned;
  }
}
