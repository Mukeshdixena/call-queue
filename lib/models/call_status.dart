import 'package:flutter/material.dart';

enum CallStatus {
  pending('Pending'),
  calling('Calling'),
  pickedUp('Picked Up'),
  conversation('Conversation'),
  noAnswer('No Answer'),
  busy('Busy'),
  rejected('Rejected'),
  failed('Failed'),
  skipped('Skipped');

  final String label;
  const CallStatus(this.label);

  static CallStatus fromString(String? value) {
    if (value == null) return CallStatus.pending;
    final normalized = value.trim().toLowerCase();
    for (final status in CallStatus.values) {
      if (status.label.toLowerCase() == normalized ||
          status.name.toLowerCase() == normalized) {
        return status;
      }
    }
    return CallStatus.pending;
  }

  bool get isProcessed {
    return this != CallStatus.pending && this != CallStatus.calling;
  }

  Color get color {
    switch (this) {
      case CallStatus.pending:
        return const Color(0xFF64748B); // Slate
      case CallStatus.calling:
        return const Color(0xFF0284C7); // Sky Blue
      case CallStatus.pickedUp:
        return const Color(0xFF10B981); // Emerald Green
      case CallStatus.conversation:
        return const Color(0xFF059669); // Dark Green
      case CallStatus.noAnswer:
        return const Color(0xFFF59E0B); // Amber
      case CallStatus.busy:
        return const Color(0xFFD97706); // Warm Amber
      case CallStatus.rejected:
        return const Color(0xFFEF4444); // Red
      case CallStatus.failed:
        return const Color(0xFFDC2626); // Deep Red
      case CallStatus.skipped:
        return const Color(0xFF8B5CF6); // Purple
    }
  }

  Color get backgroundColor {
    return color.withValues(alpha: 0.15);
  }

  IconData get icon {
    switch (this) {
      case CallStatus.pending:
        return Icons.schedule_rounded;
      case CallStatus.calling:
        return Icons.phone_in_talk_rounded;
      case CallStatus.pickedUp:
        return Icons.phone_callback_rounded;
      case CallStatus.conversation:
        return Icons.record_voice_over_rounded;
      case CallStatus.noAnswer:
        return Icons.phone_missed_rounded;
      case CallStatus.busy:
        return Icons.phone_paused_rounded;
      case CallStatus.rejected:
        return Icons.phone_disabled_rounded;
      case CallStatus.failed:
        return Icons.error_outline_rounded;
      case CallStatus.skipped:
        return Icons.skip_next_rounded;
    }
  }
}
