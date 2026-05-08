import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../theme/app_colors.dart';
import 'create_campaign_screen.dart';
import 'coming_soon_screen.dart';
import '../services/api_service.dart';

class ContactsScreen extends StatefulWidget {
  const ContactsScreen({super.key});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  List<dynamic> _contacts = [];
  List<dynamic> _groups = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      ApiService.getContacts(),
      ApiService.getContactGroups(),
    ]);

    if (mounted) {
      setState(() {
        _contacts = results[0];
        _groups = results[1];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final totalContacts = _contacts.length;
    final totalGroups = _groups.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts'),
        actions: [
          IconButton(
            icon: const Icon(Icons.contact_phone_outlined),
            onPressed: () => _importContacts(context),
            tooltip: 'Import from Phone',
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 80.0),
        child: FloatingActionButton(
          onPressed: () => _showAddContactModal(context),
          backgroundColor: AppColors.primary,
          child: const Icon(Icons.add, color: Colors.white),
        ),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _fetchData,
          child: _isLoading 
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Search Bar
                    TextField(
                      decoration: InputDecoration(
                        hintText: 'Search contact',
                        prefixIcon: const Icon(Icons.search),
                        fillColor: AppColors.background,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: AppColors.primary, width: 1),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
      
                    // Statistics Grid
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isWide = constraints.maxWidth > 500;
                        final crossAxisCount = isWide ? 4 : 2;
                        final spacing = 16.0;
                        final itemWidth = (constraints.maxWidth - (crossAxisCount - 1) * spacing) / crossAxisCount;
      
                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: [
                            SizedBox(
                              width: itemWidth,
                              child: _StatCard(
                                title: 'Contacts',
                                value: '$totalContacts',
                                icon: Icons.contacts,
                                color: AppColors.primary,
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: _StatCard(
                                title: 'Groups',
                                value: '$totalGroups',
                                icon: Icons.group_work,
                                color: AppColors.info,
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: const _StatCard(
                                title: 'Blocked',
                                value: '0',
                                icon: Icons.block,
                                color: AppColors.error,
                              ),
                            ),
                            SizedBox(
                              width: itemWidth,
                              child: const _StatCard(
                                title: 'Tags',
                                value: '0',
                                icon: Icons.label,
                                color: AppColors.secondary,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 32),
      
                    // All Contacts Header
                    Text(
                      'All contacts',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
      
                    // Contact List
                    if (_contacts.isEmpty)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 60),
                          child: Column(
                            children: [
                              Icon(Icons.contact_phone_outlined, size: 64, color: AppColors.textSecondary.withValues(alpha: 0.2)),
                              const SizedBox(height: 16),
                              Text(
                                'No contacts yet',
                                style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(height: 24),
                              ElevatedButton.icon(
                                onPressed: () => _importContacts(context),
                                icon: const Icon(Icons.add),
                                label: const Text('Import from Phone'),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      _buildContactList(),
                  ],
                ),
              ),
        ),
      ),
    );
  }

  void _showAddContactModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => DefaultTabController(
        length: 2,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const TabBar(
                tabs: [
                  Tab(text: 'Add Contact'),
                  Tab(text: 'New Group'),
                ],
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
              ),
              Flexible(
                child: SizedBox(
                  height: 350,
                  child: TabBarView(
                    children: [
                      _buildAddContactForm(ctx),
                      _buildAddGroupForm(ctx),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddContactForm(BuildContext context) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    int? selectedGroupId;
    
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ListView(
        children: [
          OutlinedButton.icon(
            onPressed: () => _importContacts(context),
            icon: const Icon(Icons.contact_phone_outlined, size: 18),
            label: const Text('Import from Device'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 45),
            ),
          ),
          const SizedBox(height: 16),
          const Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Text('OR MANUALLY', style: TextStyle(fontSize: 10, color: Colors.grey)),
              ),
              Expanded(child: Divider()),
            ],
          ),
          const SizedBox(height: 16),
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Full Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: phoneController,
            decoration: const InputDecoration(
              labelText: 'Phone Number',
              hintText: '+255718934183',
            ),
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<int>(
            decoration: const InputDecoration(labelText: 'Group (Optional)'),
            items: _groups.map<DropdownMenuItem<int>>((group) {
              return DropdownMenuItem<int>(
                value: group['id'],
                child: Text(group['name']),
              );
            }).toList(),
            onChanged: (val) => selectedGroupId = val,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty || phoneController.text.isEmpty) return;
                
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);

                final success = await ApiService.createContact({
                  'name': nameController.text,
                  'phone_number': phoneController.text,
                  if (selectedGroupId != null) 'group': selectedGroupId,
                });

                if (mounted) {
                  navigator.pop();
                  if (success) {
                    _fetchData();
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('Contact added successfully')),
                    );
                  } else {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('Failed to add contact')),
                    );
                  }
                }
              },
              child: const Text('Save Contact'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _importContacts(BuildContext context) async {
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    
    if (await Permission.contacts.request().isGranted) {
      final deviceContacts = await FlutterContacts.getContacts(withProperties: true);
      if (!context.mounted) return;
      _showDeviceContactPicker(context, deviceContacts);
    } else {
      if (!context.mounted) return;
      scaffoldMessenger.showSnackBar(
        const SnackBar(content: Text('Contacts permission denied')),
      );
    }
  }

  void _showDeviceContactPicker(BuildContext context, List<Contact> deviceContacts) {
    List<Contact> selectedContacts = [];
    int? selectedGroupId;
    String searchQuery = "";

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final filteredContacts = deviceContacts.where((c) {
            final name = c.displayName.toLowerCase();
            final phone = c.phones.isNotEmpty ? c.phones.first.number : "";
            return name.contains(searchQuery.toLowerCase()) || phone.contains(searchQuery);
          }).toList();

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 24, 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Import Contacts',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<int>(
                  decoration: const InputDecoration(labelText: 'Add to Group (Optional)'),
                  items: _groups.map<DropdownMenuItem<int>>((group) {
                    return DropdownMenuItem<int>(
                      value: group['id'],
                      child: Text(group['name']),
                    );
                  }).toList(),
                  onChanged: (val) => selectedGroupId = val,
                ),
                const SizedBox(height: 16),
                
                // Search Bar
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search device contacts',
                    prefixIcon: const Icon(Icons.search),
                    fillColor: AppColors.background,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  onChanged: (val) => setModalState(() => searchQuery = val),
                ),
                const SizedBox(height: 16),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      searchQuery.isEmpty ? 'All contacts' : 'Found ${filteredContacts.length}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextButton(
                      onPressed: () {
                        setModalState(() {
                          final allFilteredSelected = filteredContacts.every((c) => selectedContacts.contains(c));
                          if (allFilteredSelected) {
                            for (var c in filteredContacts) {
                              selectedContacts.remove(c);
                            }
                          } else {
                            for (var c in filteredContacts) {
                              if (!selectedContacts.contains(c)) {
                                selectedContacts.add(c);
                              }
                            }
                          }
                        });
                      },
                      child: Text(filteredContacts.every((c) => selectedContacts.contains(c)) && filteredContacts.isNotEmpty 
                        ? 'Deselect Visible' 
                        : 'Select Visible'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 300,
                  child: filteredContacts.isEmpty
                    ? const Center(child: Text('No contacts found'))
                    : ListView.builder(
                        itemCount: filteredContacts.length,
                        itemBuilder: (context, index) {
                          final contact = filteredContacts[index];
                          final phone = contact.phones.isNotEmpty ? contact.phones.first.number : 'No number';
                          final isSelected = selectedContacts.contains(contact);
                          
                          return CheckboxListTile(
                            title: Text(contact.displayName),
                            subtitle: Text(phone),
                            value: isSelected,
                            onChanged: (val) {
                              setModalState(() {
                                if (val == true) {
                                  selectedContacts.add(contact);
                                } else {
                                  selectedContacts.remove(contact);
                                }
                              });
                            },
                          );
                        },
                      ),
                ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: selectedContacts.isEmpty ? null : () async {
                    final scaffoldMessenger = ScaffoldMessenger.of(context);
                    final navigator = Navigator.of(context);
                    
                    navigator.pop(); // Close the picker
                    
                    // Show loading overlay
                    if (!context.mounted) return;
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) => const Center(child: CircularProgressIndicator()),
                    );

                    int successCount = 0;
                    for (var contact in selectedContacts) {
                      if (contact.phones.isEmpty) continue;
                      final phone = contact.phones.first.number.replaceAll(RegExp(r'\s+'), '');
                      
                      final success = await ApiService.createContact({
                        'name': contact.displayName,
                        'phone_number': phone,
                        if (selectedGroupId != null) 'group': selectedGroupId,
                      });
                      if (success) successCount++;
                    }
                    
                    if (mounted) {
                      navigator.pop(); // Close loading dialog
                      _fetchData();
                      scaffoldMessenger.showSnackBar(
                        SnackBar(content: Text('Successfully imported $successCount contacts')),
                      );
                    }
                  },
                  child: Text('Import (${selectedContacts.length})'),
                ),
              ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAddGroupForm(BuildContext context) {
    final nameController = TextEditingController();
    final descController = TextEditingController();

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: ListView(
        children: [
          TextField(
            controller: nameController,
            decoration: const InputDecoration(labelText: 'Group Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: descController,
            decoration: const InputDecoration(labelText: 'Description (Optional)'),
            maxLines: 2,
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () async {
                if (nameController.text.isEmpty) return;
                
                final scaffoldMessenger = ScaffoldMessenger.of(context);
                final navigator = Navigator.of(context);

                final success = await ApiService.createContactGroup({
                  'name': nameController.text,
                  'description': descController.text,
                });

                if (mounted) {
                  navigator.pop();
                  if (success) {
                    _fetchData();
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('Group created successfully')),
                    );
                  } else {
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(content: Text('Failed to create group')),
                    );
                  }
                }
              },
              child: const Text('Create Group'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactList() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _contacts.length,
      separatorBuilder: (context, index) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final contact = _contacts[index];
        final name = contact['name'] ?? 'Unknown';
        final phone = contact['phone_number'] ?? 'No phone';
        final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary.withValues(alpha: 0.1),
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      phone,
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _ActionButton(
                    icon: Icons.message,
                    color: AppColors.info,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const CreateCampaignScreen()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _ActionButton(
                    icon: Icons.remove_red_eye,
                    color: AppColors.primary,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ComingSoonScreen(title: 'Contact Details')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  value,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: color, size: 16),
      ),
    );
  }
}
