import 'package:url_launcher/url_launcher.dart';
import '../utils/phone_utils.dart';

class PhoneCallResult {
  final bool success;
  final String? errorMessage;
  final String dialedNumber;

  const PhoneCallResult({
    required this.success,
    this.errorMessage,
    required this.dialedNumber,
  });
}

class PhoneCallService {
  /// Opens the native phone dialer with the sanitized number.
  /// Does NOT directly make a phone call without user action in dialer.
  static Future<PhoneCallResult> makeCall(String rawPhoneNumber) async {
    final cleaned = PhoneUtils.cleanForDialer(rawPhoneNumber);

    if (cleaned.isEmpty || !PhoneUtils.isValidPhoneNumber(cleaned)) {
      return PhoneCallResult(
        success: false,
        errorMessage: 'Invalid phone number format: "$rawPhoneNumber"',
        dialedNumber: rawPhoneNumber,
      );
    }

    final Uri phoneUri = Uri(
      scheme: 'tel',
      path: cleaned,
    );

    try {
      final bool canLaunch = await canLaunchUrl(phoneUri);
      if (canLaunch) {
        final bool launched = await launchUrl(
          phoneUri,
          mode: LaunchMode.externalApplication,
        );
        if (launched) {
          return PhoneCallResult(success: true, dialedNumber: cleaned);
        }
      }

      // Fallback direct attempt if canLaunchUrl returned false (can happen on some Android versions)
      final bool fallbackLaunched = await launchUrl(
        phoneUri,
        mode: LaunchMode.externalApplication,
      );

      if (fallbackLaunched) {
        return PhoneCallResult(success: true, dialedNumber: cleaned);
      }

      return PhoneCallResult(
        success: false,
        errorMessage: 'Could not open phone dialer on this device.',
        dialedNumber: cleaned,
      );
    } catch (e) {
      return PhoneCallResult(
        success: false,
        errorMessage: 'Failed to launch dialer: ${e.toString()}',
        dialedNumber: cleaned,
      );
    }
  }
}
