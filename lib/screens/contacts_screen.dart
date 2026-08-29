import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/call_status.dart';
import '../models/contact.dart';
import '../providers/queue_provider.dart';
import '../widgets/contact_card.dart';
import 'contact_detail_screen.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<QueueProvider>();
    final contacts = provider.allContacts;
    final selectedFilter = provider.filterStatus;

    return Scaffold(
      appBar: AppBar(
        title: const Text('All Contacts'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(115),
          child: Column(
            children: [
              // Search field
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 4.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search by name or phone number...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded),
                            onPressed: () {
                              _searchController.clear();
                              provider.setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                  onChanged: (value) {
                    provider.setSearchQuery(value);
                  },
                ),
              ),
              // Status filter chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Row(
                  children: [
                    FilterChip(
                      label: Text('All (${provider.totalContacts})'),
                      selected: selectedFilter == null,
                      onSelected: (_) => provider.setFilterStatus(null),
                    ),
                    const SizedBox(width: 8),
                    ...CallStatus.values.map((status) {
                      final count = provider.statusCounts[status.label] ?? 0;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8.0),
                        child: FilterChip(
                          avatar: Icon(status.icon, size: 14, color: status.color),
                          label: Text('${status.label} ($count)'),
                          selected: selectedFilter == status,
                          selectedColor: status.color.withValues(alpha: 0.2),
                          onSelected: (_) {
                            provider.setFilterStatus(selectedFilter == status ? null : status);
                          },
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: contacts.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.search_off_rounded,
                      size: 64,
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.3),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      provider.totalContacts == 0
                          ? 'No contacts found'
                          : 'No matching contacts',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      provider.totalContacts == 0
                          ? 'Import contacts from the Import tab to get started.'
                          : 'Try changing your search query or filter selection.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              itemCount: contacts.length,
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return ContactListItemCard(
                  contact: contact,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ContactDetailScreen(contact: contact),
                      ),
                    );
                  },
                  onCallTap: () => _handleCall(context, provider, contact),
                );
              },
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
    }
  }
}
