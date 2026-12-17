import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../providers/auth_provider.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_safety_disclaimer.dart';

class EmergencyContactsScreen extends StatefulWidget {
  const EmergencyContactsScreen({super.key});

  @override
  State<EmergencyContactsScreen> createState() =>
      _EmergencyContactsScreenState();
}

class _EmergencyContactsScreenState extends State<EmergencyContactsScreen> {
  List<Map<String, dynamic>> _contacts = [];

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;

  static const int maxContacts = 5;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    try {
      final response = await context.read<AuthProvider>().getProfile();

      if (response['success'] != true ||
          response['data'] is! Map ||
          response['data']['profile'] is! Map) {
        throw Exception('Invalid profile response.');
      }

      final profile = Map<String, dynamic>.from(response['data']['profile']);

      final rawContacts = profile['emergencyContacts'];

      final contacts =
          rawContacts is List
              ? rawContacts
                  .whereType<Map>()
                  .map((contact) => Map<String, dynamic>.from(contact))
                  .toList()
              : <Map<String, dynamic>>[];

      if (!mounted) return;

      setState(() {
        _contacts = contacts;
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _saveContacts(List<Map<String, dynamic>> contacts) async {
    setState(() => _isSaving = true);

    try {
      final response = await context.read<AuthProvider>().updateProfile({
        'emergencyContacts': contacts,
      });

      if (response['success'] != true) {
        throw Exception('Could not save emergency contacts.');
      }

      final profile = response['data']['profile'];

      final savedContacts =
          (profile['emergencyContacts'] as List)
              .map((contact) => Map<String, dynamic>.from(contact))
              .toList();

      if (!mounted) return;

      setState(() {
        _contacts = savedContacts;
        _isSaving = false;
      });

      _showMessage('Emergency contacts saved successfully.');
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _showContactDialog({
    Map<String, dynamic>? existingContact,
    int? editIndex,
  }) async {
    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (_) => EmergencyContactDialog(existingContact: existingContact),
    );

    if (result == null || !mounted) return;

    final normalizedPhone = result['phone']!;

    final duplicate = _contacts.asMap().entries.any((entry) {
      if (entry.key == editIndex) return false;

      final existingPhone = entry.value['phone'].toString().replaceAll(
        RegExp(r'\D'),
        '',
      );

      return existingPhone == normalizedPhone;
    });

    if (duplicate) {
      _showMessage('This phone number is already saved.');
      return;
    }

    final updatedContacts = List<Map<String, dynamic>>.from(_contacts);

    if (editIndex != null) {
      updatedContacts[editIndex] = result;
    } else {
      if (_contacts.length >= maxContacts) {
        _showMessage('You can add a maximum of 5 contacts.');
        return;
      }

      updatedContacts.add(result);
    }

    await _saveContacts(updatedContacts);
  }

  Future<void> _deleteContact(int index) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Remove Contact'),
            content: Text(
              'Are you sure you want to remove '
              '${_contacts[index]['name']}?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text(
                  'Remove',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ],
          ),
    );

    if (confirmed != true || !mounted) return;

    final updatedContacts = List<Map<String, dynamic>>.from(_contacts);

    updatedContacts.removeAt(index);

    await _saveContacts(updatedContacts);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const AvAppBar(title: 'Emergency Contacts', showBackButton: true),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _buildError()
              : Stack(
                children: [
                  RefreshIndicator(
                    onRefresh: _loadContacts,
                    child: ListView(
                      padding: const EdgeInsets.all(20),
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer
                                .withValues(alpha: 0.55),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.health_and_safety_outlined,
                                size: 38,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Your safety matters',
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      'Add trusted people who can be '
                                      'contacted during an emergency.',
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Saved Contacts',
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('${_contacts.length}/$maxContacts'),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (_contacts.isEmpty)
                          _buildEmptyState()
                        else
                          ...List.generate(
                            _contacts.length,
                            (index) => _buildContactCard(index),
                          ),
                        const SizedBox(height: 18),
                        if (_contacts.length < maxContacts)
                          OutlinedButton.icon(
                            onPressed:
                                _isSaving ? null : () => _showContactDialog(),
                            icon: const Icon(Icons.add),
                            label: const Text('Add Emergency Contact'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(double.infinity, 52),
                            ),
                          ),
                        const SizedBox(height: 24),
                        const AvSafetyDisclaimer(),
                        const SizedBox(height: 30),
                      ],
                    ),
                  ),
                  if (_isSaving)
                    Container(
                      color: Colors.black.withValues(alpha: 0.12),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                ],
              ),
    );
  }

  Future<void> _callContact(String phone) async {
    final digits = phone.replaceAll(RegExp(r'\D'), '');

    if (digits.length != 10) {
      _showMessage('Invalid contact number.');
      return;
    }

    final uri = Uri(scheme: 'tel', path: '+91$digits');

    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
      } else {
        _showMessage('Unable to open the phone dialer.');
      }
    } catch (e) {
      _showMessage('Could not initiate the call.');
    }
  }

  Widget _buildContactCard(int index) {
    final contact = _contacts[index];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            const CircleAvatar(radius: 25, child: Icon(Icons.person_outline)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    contact['name']?.toString() ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(contact['relationship']?.toString() ?? ''),
                  const SizedBox(height: 4),
                  Text(
                    contact['phone']?.toString() ?? '',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Call contact',
              onPressed:
                  _isSaving
                      ? null
                      : () => _callContact(contact['phone']?.toString() ?? ''),
              icon: const Icon(Icons.call, color: Colors.green),
              style: IconButton.styleFrom(
                backgroundColor: Colors.green.withValues(alpha: 0.10),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _showContactDialog(
                    existingContact: contact,
                    editIndex: index,
                  );
                } else if (value == 'delete') {
                  _deleteContact(index);
                }
              },
              itemBuilder:
                  (context) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Remove')),
                  ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 32),
        child: Column(
          children: [
            Icon(
              Icons.contact_emergency_outlined,
              size: 54,
              color: Colors.grey[500],
            ),
            const SizedBox(height: 14),
            const Text(
              'No emergency contacts yet',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Add a family member or trusted person '
              'so they can be contacted when needed.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 50, color: Colors.red),
            const SizedBox(height: 12),
            const Text(
              'Unable to load emergency contacts',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });
                _loadContacts();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Owns the form controllers for the entire lifetime of the dialog.
class EmergencyContactDialog extends StatefulWidget {
  final Map<String, dynamic>? existingContact;

  const EmergencyContactDialog({super.key, this.existingContact});

  @override
  State<EmergencyContactDialog> createState() => _EmergencyContactDialogState();
}

class _EmergencyContactDialogState extends State<EmergencyContactDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _relationshipController;

  @override
  void initState() {
    super.initState();

    final contact = widget.existingContact;

    _nameController = TextEditingController(
      text: contact?['name']?.toString() ?? '',
    );

    final savedPhone = contact?['phone']?.toString() ?? '';
    var localPhone = savedPhone.replaceAll(RegExp(r'\D'), '');

    // Support previously saved numbers containing India's +91 prefix.
    if (localPhone.length == 12 && localPhone.startsWith('91')) {
      localPhone = localPhone.substring(2);
    }

    _phoneController = TextEditingController(text: localPhone);

    _relationshipController = TextEditingController(
      text: contact?['relationship']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _relationshipController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    Navigator.of(context).pop({
      'name': _nameController.text.trim(),
      'phone': _phoneController.text.trim(),
      'relationship': _relationshipController.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existingContact != null;

    return AlertDialog(
      title: Text(
        isEditing ? 'Edit Emergency Contact' : 'Add Emergency Contact',
      ),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter the contact name.';
                  }

                  if (value.trim().length > 60) {
                    return 'Name must be 60 characters or fewer.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                maxLength: 10,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(10),
                ],
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: '9876543210',
                  prefixText: '+91 ',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                  counterText: '',
                ),
                validator: (value) {
                  final phone = value?.trim() ?? '';

                  if (phone.isEmpty) {
                    return 'Enter a phone number.';
                  }

                  if (!RegExp(r'^[6-9][0-9]{9}$').hasMatch(phone)) {
                    return 'Enter a valid 10-digit Indian mobile number.';
                  }

                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _relationshipController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Relationship',
                  hintText: 'Parent, Sibling, Friend...',
                  prefixIcon: Icon(Icons.people_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Enter the relationship.';
                  }

                  if (value.trim().length > 40) {
                    return 'Maximum 40 characters.';
                  }

                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
