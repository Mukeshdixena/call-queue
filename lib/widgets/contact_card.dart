import 'package:flutter/material.dart';
import '../models/contact.dart';
import '../utils/date_utils.dart';
import '../utils/phone_utils.dart';
import 'status_badge.dart';

class ContactListItemCard extends StatelessWidget {
  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback onCallTap;

  const ContactListItemCard({
    super.key,
    required this.contact,
    required this.onTap,
    required this.onCallTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasName = contact.name.trim().isNotEmpty;
    final displayName = hasName ? contact.name : 'Unknown Contact';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              // Avatar circle with first letter or phone icon
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: contact.status.color.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: hasName
                      ? Text(
                          displayName[0].toUpperCase(),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: contact.status.color,
                          ),
                        )
                      : Icon(
                          Icons.person_rounded,
                          size: 22,
                          color: contact.status.color,
                        ),
                ),
              ),
              const SizedBox(width: 14),
              // Contact details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        StatusBadge(status: contact.status, compact: true),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      PhoneUtils.formatDisplay(contact.phone),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.75),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (contact.callCount > 0) ...[
                          Icon(
                            Icons.call_made_rounded,
                            size: 13,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${contact.callCount} call${contact.callCount > 1 ? 's' : ''}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Text(
                            contact.lastCalledAt != null
                                ? 'Called ${AppDateUtils.formatRelative(contact.lastCalledAt)}'
                                : 'Imported ${AppDateUtils.formatDate(contact.importedAt)}',
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    if (contact.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          contact.notes,
                          style: TextStyle(
                            fontSize: 11,
                            fontStyle: FontStyle.italic,
                            color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              // Direct quick call icon button
              IconButton(
                onPressed: onCallTap,
                icon: const Icon(Icons.phone_rounded),
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF10B981).withValues(alpha: 0.12),
                  foregroundColor: const Color(0xFF10B981),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
