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

  String? _error;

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

  // Navigate to profile sections.
  void _openSection(String route) {
    context.push(route);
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

  // Profile overview.
  Widget _buildProfile() {
    final email = _profile?['email']?.toString() ?? '';
    final uid = _profile?['uid']?.toString() ?? '';
    final name = _profile?['name']?.toString() ?? '';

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
              name.isEmpty ? 'User' : name,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),

          const SizedBox(height: 6),

          // User email.
          Center(
            child: Text(
              email,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: Colors.grey[700]),
            ),
          ),

          const SizedBox(height: 28),

          _sectionTitle('Account'),

          Card(
            child: Column(
              children: [
                _profileTile(
                  icon: Icons.person_outline,
                  title: 'Personal Information',
                  subtitle: 'Manage your account details',
                  route: '/profile/personal',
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

          const SizedBox(height: 24),

          _sectionTitle('Health & Emergency'),

          Card(
            child: Column(
              children: [
                _profileTile(
                  icon: Icons.health_and_safety_outlined,
                  title: 'Health Information',
                  subtitle: 'View your health profile',
                  route: '/profile/health',
                ),
                const Divider(height: 1),
                _profileTile(
                  icon: Icons.contact_emergency_outlined,
                  title: 'Emergency Contacts',
                  subtitle: 'Manage emergency contact details',
                  route: '/profile/emergency-contacts',
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _sectionTitle('App & Account Settings'),

          Card(
            child: Column(
              children: [
                _profileTile(
                  icon: Icons.tune_outlined,
                  title: 'Preferences',
                  subtitle: 'Language and accessibility settings',
                  route: '/profile/preferences',
                ),
                const Divider(height: 1),
                _profileTile(
                  icon: Icons.security_outlined,
                  title: 'Security',
                  subtitle: 'Account security information',
                  route: '/profile/security',
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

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

          const SizedBox(height: 24),

          const AvSafetyDisclaimer(),

          const SizedBox(height: 24),

          // Logout button.
          OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text('Logout', style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 52),
            ),
          ),

          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // Reusable profile navigation tile.
  Widget _profileTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required String route,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(subtitle),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => _openSection(route),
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
