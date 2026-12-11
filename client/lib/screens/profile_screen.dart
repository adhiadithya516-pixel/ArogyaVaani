import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../config/theme.dart';
import '../providers/auth_provider.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_bottom_nav.dart';
import '../widgets/common/av_safety_disclaimer.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _profile;

  bool _isLoading = true;
  bool _isSaving = false;

  String? _error;

  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  // Retrieve profile from backend.
  Future<void> _loadProfile() async {
    try {
      final response = await context.read<AuthProvider>().getProfile();

      if (response['success'] != true ||
          response['data'] is! Map ||
          response['data']['profile'] is! Map) {
        throw Exception('Invalid profile response.');
      }

      final profile = Map<String, dynamic>.from(response['data']['profile']);

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _nameController.text = profile['name']?.toString() ?? '';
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

  // Save profile changes through backend.
  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      _showMessage('Name cannot be empty.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final response = await context.read<AuthProvider>().updateProfile({
        'name': name,
      });

      if (response['success'] != true ||
          response['data'] is! Map ||
          response['data']['profile'] is! Map) {
        throw Exception('Invalid profile update response.');
      }

      final updatedProfile = Map<String, dynamic>.from(
        response['data']['profile'],
      );

      if (!mounted) return;

      setState(() {
        _profile = updatedProfile;
        _nameController.text = updatedProfile['name']?.toString() ?? name;
        _isSaving = false;
      });

      _showMessage('Profile updated successfully.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // Logout confirmation and navigation.
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Logout'),
            content: const Text('Are you sure you want to logout?'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext, false);
                },
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  Navigator.pop(dialogContext, true);
                },
                child: const Text('Logout'),
              ),
            ],
          ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await context.read<AuthProvider>().logout();

      if (mounted) {
        context.go('/onboarding');
      }
    } catch (e) {
      if (mounted) {
        _showMessage('Logout failed: $e');
      }
    }
  }

  // Display messages.
  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  // Edit name dialog.
  Future<void> _editName() async {
    final updatedName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return _EditNameDialog(initialName: _nameController.text);
      },
    );

    if (!mounted || updatedName == null) return;

    if (updatedName.trim().isEmpty) {
      _showMessage('Name cannot be empty.');
      return;
    }

    _nameController.text = updatedName.trim();

    await _saveProfile();
  }

  // Bottom navigation.
  void _onNavTap(int index) {
    const routes = [
      '/dashboard',
      '/reports',
      '/medicine',
      '/symptoms',
      '/profile',
    ];

    if (index >= 0 && index < routes.length) {
      context.go(routes[index]);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AvAppBar(title: 'My Health Profile'),
      body:
          _isLoading
              ? const Center(child: CircularProgressIndicator())
              : _error != null
              ? _buildError()
              : _buildProfile(),
      bottomNavigationBar: AvBottomNav(currentIndex: 4, onTap: _onNavTap),
    );
  }

  // Error screen.
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 56, color: Colors.red),
            const SizedBox(height: 16),
            const Text(
              'Unable to load your profile',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _isLoading = true;
                  _error = null;
                });

                _loadProfile();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  // Profile screen UI.
  Widget _buildProfile() {
    final email = _profile?['email']?.toString() ?? '';

    final uid = _profile?['uid']?.toString() ?? '';

    final name = _profile?['name']?.toString() ?? '';

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Profile avatar.
          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: AppTheme.primarySurface,
              child: const Icon(
                Icons.person,
                size: 55,
                color: AppTheme.primaryColor,
              ),
            ),
          ),

          const SizedBox(height: 16),

          // User name.
          Center(
            child: Text(
              name,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 6),

          // User email.
          Center(
            child: Text(
              email,
              style: TextStyle(fontSize: 15, color: Colors.grey[700]),
            ),
          ),

          const SizedBox(height: 28),

          _sectionTitle('Personal Information'),

          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.person_outline),
                  title: const Text('Full Name'),
                  subtitle: Text(name),
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: _isSaving ? null : _editName,
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.email_outlined),
                  title: const Text('Email Address'),
                  subtitle: Text(email),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          _sectionTitle('Account Information'),

          Card(
            child: ListTile(
              leading: const Icon(Icons.verified_user_outlined),
              title: const Text('Account ID'),
              subtitle: Text(
                uid.isEmpty
                    ? 'Unavailable'
                    : '${uid.substring(0, uid.length > 12 ? 12 : uid.length)}...',
              ),
            ),
          ),

          const SizedBox(height: 20),

          _sectionTitle('Emergency Contacts'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Emergency contact management will be added in the next step.',
                style: TextStyle(color: Colors.grey[700]),
              ),
            ),
          ),

          const SizedBox(height: 20),

          const AvSafetyDisclaimer(),

          const SizedBox(height: 24),

          // Save button.
          if (_isSaving)
            const Center(child: CircularProgressIndicator())
          else
            ElevatedButton.icon(
              onPressed: _saveProfile,
              icon: const Icon(Icons.save),
              label: const Text('Save Profile'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 52),
              ),
            ),

          const SizedBox(height: 12),

          // Logout button.
          OutlinedButton.icon(
            onPressed: _isSaving ? null : _logout,
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text('Logout', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),

          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
      ),
    );
  }
}

// Separate dialog widget to manage TextEditingController lifecycle.
class _EditNameDialog extends StatefulWidget {
  final String initialName;

  const _EditNameDialog({required this.initialName});

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();

    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Name'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(
          labelText: 'Full name',
          border: OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context, _controller.text.trim());
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
