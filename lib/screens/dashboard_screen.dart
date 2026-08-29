import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/call_status.dart';
import '../models/contact.dart';
import '../providers/queue_provider.dart';
import '../utils/date_utils.dart';
import '../utils/phone_utils.dart';
import '../widgets/call_button.dart';
import '../widgets/status_badge.dart';
import '../widgets/status_selector.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback onNavigateToImport;

  const DashboardScreen({
    super.key,
    required this.onNavigateToImport,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final TextEditingController _notesController = TextEditingController();
  CallStatus? _selectedOutcome;
  String? _lastContactId;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _syncContactForm(Contact? contact) {
    if (contact != null && contact.id != _lastContactId) {
      _lastContactId = contact.id;
      _notesController.text = contact.notes;
      _selectedOutcome = contact.status.isProcessed ? contact.status : null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<QueueProvider>();

    if (provider.isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final queue = provider.queue;
    final currentContact = provider.currentContact;
    final total = provider.totalContacts;
    final processed = provider.processedContactsCount;
    final currentIndex = provider.currentIndex;

    _syncContactForm(currentContact);

    if (queue.isEmpty || currentContact == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Calling Queue'),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.contact_phone_outlined,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Your Queue is Empty',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Import an Excel (.xlsx) or CSV file from your device to populate your calling queue.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: widget.onNavigateToImport,
                  icon: const Icon(Icons.file_upload_outlined),
                  label: const Text('Import Contacts'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final double progress = total > 0 ? (processed / total) : 0.0;
    final contactName = currentContact.name.trim().isNotEmpty
        ? currentContact.name
        : 'Unknown Contact';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Calling Queue'),
        actions: [
          IconButton(
            icon: const Icon(Icons.list_alt_rounded),
            tooltip: 'Jump to Contact',
            onPressed: () => _showJumpToDialog(context, provider),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () => provider.refreshAll(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Progress Banner
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Queue Progress',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                        ),
                      ),
                      Text(
                        '$processed / $total processed',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.15),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        progress == 1.0 ? const Color(0xFF10B981) : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Contact ${currentIndex + 1} of $total',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                        ),
                      ),
                      Text(
                        '${provider.pendingContactsCount} Pending Remaining',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0284C7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Prominent Current Contact Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: theme.colorScheme.primary.withValues(alpha: 0.2),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Status & Call count row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      StatusBadge(status: currentContact.status),
                      if (currentContact.callCount > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Called ${currentContact.callCount}x',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Large Contact Name
                  Text(
                    contactName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.5,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),

                  // Large Phone Number
                  Text(
                    PhoneUtils.formatDisplay(currentContact.phone),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Last called info
                  if (currentContact.lastCalledAt != null)
                    Text(
                      'Last called: ${AppDateUtils.formatRelative(currentContact.lastCalledAt)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),

                  const SizedBox(height: 20),

                  // Call Button
                  CallButton(
                    phoneNumber: currentContact.phone,
                    isCalling: provider.isDialing,
                    onPressed: () => _handleCall(context, provider, currentContact),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Call Outcome & Notes Card
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.cardTheme.color,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.15),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusSelector(
                    selectedStatus: _selectedOutcome,
                    onStatusSelected: (status) {
                      setState(() {
                        _selectedOutcome = status;
                      });
                    },
                  ),
                  const SizedBox(height: 16),

                  // Notes Text Field
                  const Text(
                    'Notes / Remarks',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      hintText: 'Add conversation notes, next steps, or follow-up details...',
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Save & Next Action
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: () => _handleSaveAndNext(context, provider, currentContact),
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text(
                        'SAVE & NEXT CONTACT',
                        style: TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.5),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Queue Navigation Controls (Previous, Next, Skip)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: currentIndex > 0 ? () => provider.previousContact() : null,
                    icon: const Icon(Icons.chevron_left_rounded),
                    label: const Text('Previous'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _handleSkip(context, provider, currentContact),
                    icon: const Icon(Icons.skip_next_rounded),
                    label: const Text('Skip'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: currentIndex < queue.length - 1 ? () => provider.nextContact() : null,
                    icon: const Icon(Icons.chevron_right_rounded),
                    label: const Text('Next'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Future<void> _handleCall(BuildContext context, QueueProvider provider, Contact contact) async {
    final result = await provider.makeCall(contact);
    if (!context.mounted) return;

    if (!result.success && result.errorMessage != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.errorMessage!),
          backgroundColor: Colors.redAccent,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dialing ${PhoneUtils.formatDisplay(contact.phone)}... Select outcome when done.'),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> _handleSaveAndNext(BuildContext context, QueueProvider provider, Contact contact) async {
    final outcome = _selectedOutcome ?? CallStatus.pickedUp;
    final notes = _notesController.text;

    await provider.saveCallOutcome(
      contact: contact,
      outcome: outcome,
      notes: notes,
    );

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved "${outcome.label}" for ${contact.name.isNotEmpty ? contact.name : contact.phone}'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleSkip(BuildContext context, QueueProvider provider, Contact contact) async {
    await provider.saveCallOutcome(
      contact: contact,
      outcome: CallStatus.skipped,
      notes: _notesController.text,
    );
  }

  void _showJumpToDialog(BuildContext context, QueueProvider provider) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.6,
          maxChildSize: 0.9,
          builder: (_, controller) {
            return Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text(
                    'Jump to Contact in Queue',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: controller,
                    itemCount: provider.queue.length,
                    itemBuilder: (context, index) {
                      final item = provider.queue[index];
                      final isCurrent = index == provider.currentIndex;
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: item.status.color.withValues(alpha: 0.15),
                          child: Text(
                            '${index + 1}',
                            style: TextStyle(
                              color: item.status.color,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        title: Text(
                          item.name.isNotEmpty ? item.name : 'Unknown Contact',
                          style: TextStyle(
                            fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                        subtitle: Text(PhoneUtils.formatDisplay(item.phone)),
                        trailing: StatusBadge(status: item.status, compact: true),
                        selected: isCurrent,
                        onTap: () {
                          provider.jumpToIndex(index);
                          Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
