import 'package:flutter/material.dart';
import '../models/call_status.dart';

class StatusSelector extends StatelessWidget {
  final CallStatus? selectedStatus;
  final ValueChanged<CallStatus> onStatusSelected;

  const StatusSelector({
    super.key,
    required this.selectedStatus,
    required this.onStatusSelected,
  });

  static const List<CallStatus> outcomeStatuses = [
    CallStatus.pickedUp,
    CallStatus.conversation,
    CallStatus.noAnswer,
    CallStatus.busy,
    CallStatus.rejected,
    CallStatus.failed,
    CallStatus.skipped,
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What happened during the call?',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: outcomeStatuses.map((status) {
            final isSelected = selectedStatus == status;
            final color = status.color;

            return InkWell(
              onTap: () => onStatusSelected(status),
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color
                      : color.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isSelected ? color : color.withValues(alpha: 0.3),
                    width: isSelected ? 2 : 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: color.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          )
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      status.icon,
                      size: 16,
                      color: isSelected ? Colors.white : color,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      status.label,
                      style: TextStyle(
                        color: isSelected ? Colors.white : color,
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
