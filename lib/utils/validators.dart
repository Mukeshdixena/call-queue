import 'phone_utils.dart';

class Validators {
  static String? validatePhone(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number cannot be empty';
    }
    if (!PhoneUtils.isValidPhoneNumber(value)) {
      return 'Please enter a valid phone number (digits and optional country code)';
    }
    return null;
  }

  static String? validateName(String? value) {
    if (value != null && value.trim().length > 100) {
      return 'Name cannot exceed 100 characters';
    }
    return null;
  }

  static bool isSupportedImportFile(String path) {
    final lower = path.toLowerCase();
    return lower.endsWith('.csv') || lower.endsWith('.xlsx');
  }
}
