import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_safety_disclaimer.dart';

class PersonalInformationScreen extends StatefulWidget {
  const PersonalInformationScreen({super.key});

  @override
  State<PersonalInformationScreen> createState() =>
      _PersonalInformationScreenState();
}

class _PersonalInformationScreenState extends State<PersonalInformationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();

  Map<String, dynamic>? _profile;

  bool _isLoading = true;
  bool _isSaving = false;

  String? _error;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Load user profile from backend.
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

  // Update user's name.
  Future<void> _saveProfile() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final updatedName = _nameController.text.trim();
    final currentName = _profile?['name']?.toString() ?? '';

    if (updatedName == currentName) {
      _showMessage('No changes to save.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final response = await context.read<AuthProvider>().updateProfile({
        'name': updatedName,
      });

      if (response['success'] != true ||
          response['data'] is! Map ||
          response['data']['profile'] is! Map) {
        throw Exception(
          response['message']?.toString() ?? 'Unable to update profile.',
        );
      }

      final updatedProfile = Map<String, dynamic>.from(
        response['data']['profile'],
      );

      if (!mounted) return;

      setState(() {
        _profile = updatedProfile;
        _nameController.text =
            updatedProfile['name']?.toString() ?? updatedName;
        _isSaving = false;
      });

      _showMessage('Personal information updated successfully.');
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSaving = false;
      });

      _showMessage(
        'Update failed: ${e.toString().replaceFirst('Exception: ', '')}',
      );
    }
  }

  // Display feedback.
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  // Build loading screen.
  Widget _buildLoading() {
    return const Center(child: CircularProgressIndicator());
  }

  // Build error screen.
  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, color: Colors.red, size: 55),
            const SizedBox(height: 16),
            const Text(
              'Unable to load personal information',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              _error ?? 'Something went wrong.',
              textAlign: TextAlign.center,
            ),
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
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  // Reusable information field.
  Widget _buildReadOnlyField({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 9),
        TextFormField(
          initialValue: value.isEmpty ? 'Not available' : value,
          readOnly: true,
          decoration: InputDecoration(
            prefixIcon: Icon(icon),
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  // Main personal information form.
  Widget _buildProfileForm() {
    final email = _profile?['email']?.toString() ?? '';

    final uid =
        context.read<AuthProvider>().user?.uid ??
        _profile?['uid']?.toString() ??
        '';

    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 12),

          // Profile avatar.
          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              child: Icon(
                Icons.person_outline,
                size: 55,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),

          const SizedBox(height: 18),

          const Center(
            child: Text(
              'Personal Information',
              style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 8),

          const Center(
            child: Text(
              'Manage your basic account details.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15),
            ),
          ),

          const SizedBox(height: 30),

          // Account details.
          const Text(
            'Account Details',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),

          const SizedBox(height: 18),

          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Editable name.
                const Text(
                  'Full Name',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),

                const SizedBox(height: 9),

                TextFormField(
                  controller: _nameController,
                  enabled: !_isSaving,
                  textCapitalization: TextCapitalization.words,
                  keyboardType: TextInputType.name,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.person_outline),
                    hintText: 'Enter your full name',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please enter your name.';
                    }

                    if (value.trim().length < 2) {
                      return 'Name must contain at least 2 characters.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 22),

                // Read-only email.
                _buildReadOnlyField(
                  label: 'Email Address',
                  value: email,
                  icon: Icons.email_outlined,
                ),

                const SizedBox(height: 22),

                // Read-only UID.
                _buildReadOnlyField(
                  label: 'Firebase Account ID',
                  value: uid,
                  icon: Icons.verified_user_outlined,
                ),

                const SizedBox(height: 30),

                // Save button.
                SizedBox(
                  height: 54,
                  child: ElevatedButton.icon(
                    onPressed: _isSaving ? null : _saveProfile,
                    icon:
                        _isSaving
                            ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                            : const Icon(Icons.save_outlined),
                    label: Text(
                      _isSaving ? 'Saving...' : 'Save Changes',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 30),

          // Account information note.
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Your email address and Firebase Account ID '
                      'are linked to your account and cannot be '
                      'edited from this screen.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          const AvSafetyDisclaimer(),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AvAppBar(
        title: 'Personal Information',
        showBackButton: true,
      ),
      body: SafeArea(
        child:
            _isLoading
                ? _buildLoading()
                : _error != null
                ? _buildError()
                : _buildProfileForm(),
      ),
    );
  }
}
