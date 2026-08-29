import 'package:intl/intl.dart';

class AppDateUtils {
  static final DateFormat _timeFormat = DateFormat('hh:mm a');
  static final DateFormat _dateFormat = DateFormat('MMM dd, yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('MMM dd, yyyy • hh:mm a');

  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return 'Never';
    return _dateTimeFormat.format(dateTime.toLocal());
  }

  static String formatDate(DateTime? dateTime) {
    if (dateTime == null) return 'Never';
    return _dateFormat.format(dateTime.toLocal());
  }

  static String formatRelative(DateTime? dateTime) {
    if (dateTime == null) return 'Never called';

    final now = DateTime.now();
    final difference = now.difference(dateTime.toLocal());

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      final mins = difference.inMinutes;
      return '$mins min${mins > 1 ? 's' : ''} ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours hr${hours > 1 ? 's' : ''} ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday at ${_timeFormat.format(dateTime.toLocal())}';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} days ago';
    } else {
      return _dateTimeFormat.format(dateTime.toLocal());
    }
  }
}
