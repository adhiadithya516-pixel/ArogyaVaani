import 'package:flutter/material.dart';

import '../models/health_profile_model.dart';
import '../services/health_profile_service.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_safety_disclaimer.dart';

class HealthInformationScreen extends StatefulWidget {
  const HealthInformationScreen({super.key});

  @override
  State<HealthInformationScreen> createState() =>
      _HealthInformationScreenState();
}

class _HealthInformationScreenState extends State<HealthInformationScreen> {
  final HealthProfileService _service = HealthProfileService();

  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();

  HealthProfileModel _profile = const HealthProfileModel();

  bool _isLoading = true;
  bool _isSaving = false;

  String? _error;

  static const List<String> _bloodGroups = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    'O+',
    'O-',
  ];

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    try {
      final profile = await _service.getHealthProfile();

      if (!mounted) return;

      setState(() {
        _profile = profile;
        _heightController.text = profile.height?.toString() ?? '';
        _weightController.text = profile.weight?.toString() ?? '';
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

  Future<void> _saveProfile() async {
    final height = _heightController.text.trim().isEmpty
        ? null
        : double.tryParse(_heightController.text.trim());

    final weight = _weightController.text.trim().isEmpty
        ? null
        : double.tryParse(_weightController.text.trim());

    if (_heightController.text.trim().isNotEmpty &&
        (height == null || height <= 0 || height > 300)) {
      _showMessage('Enter a valid height between 0 and 300 cm.');
      return;
    }

    if (_weightController.text.trim().isNotEmpty &&
        (weight == null || weight <= 0 || weight > 1000)) {
      _showMessage('Enter a valid weight between 0 and 1000 kg.');
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updatedProfile = HealthProfileModel(
        bloodGroup: _profile.bloodGroup,
        height: height,
        weight: weight,
        allergies: _profile.allergies,
        existingConditions: _profile.existingConditions,
        currentMedications: _profile.currentMedications,
      );

      final savedProfile = await _service.updateHealthProfile(updatedProfile);

      if (!mounted) return;

      setState(() {
        _profile = savedProfile;
        _isSaving = false;
      });

      _heightController.text = savedProfile.height?.toString() ?? '';
      _weightController.text = savedProfile.weight?.toString() ?? '';

      _showMessage('Health information saved successfully.');
    } catch (e) {
      if (!mounted) return;

      setState(() => _isSaving = false);

      _showMessage(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  Future<void> _addListItem(String title, List<String> items) async {
    final value = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return _AddHealthListItemDialog(title: title);
      },
    );

    if (value == null || !mounted) return;

    if (items.length >= 100) {
      _showMessage('Maximum of 100 entries allowed.');
      return;
    }

    if (items.any((item) => item.toLowerCase() == value.toLowerCase())) {
      _showMessage('This entry already exists.');
      return;
    }

    setState(() {
      items.add(value);
    });
  }

  void _removeListItem(List<String> items, int index) {
    setState(() {
      items.removeAt(index);
    });
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge
            ?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _listSection(String title, List<String> items) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                IconButton(
                  tooltip: 'Add $title',
                  onPressed: () => _addListItem(title, items),
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Text('No entries added.'),
              )
            else
              ...List.generate(
                items.length,
                (index) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(items[index]),
                  trailing: IconButton(
                    tooltip: 'Remove ${items[index]}',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _removeListItem(items, index),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AvAppBar(title: 'Health Information', showBackButton: true),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? _buildError()
          : _buildForm(),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.red),
            const SizedBox(height: 12),
            const Text('Unable to load health information'),
            const SizedBox(height: 8),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 16),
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

  Widget _buildForm() {
    return RefreshIndicator(
      onRefresh: _loadProfile,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            'Keep your health information updated for safer and more '
            'personalised healthcare assistance.',
          ),

          _sectionTitle('Basic Information'),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _profile.bloodGroup.isEmpty
                        ? null
                        : _profile.bloodGroup,
                    decoration: const InputDecoration(
                      labelText: 'Blood Group',
                      border: OutlineInputBorder(),
                    ),
                    items: _bloodGroups
                        .map(
                          (group) => DropdownMenuItem<String>(
                            value: group,
                            child: Text(group),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      setState(() {
                        _profile = HealthProfileModel(
                          bloodGroup: value ?? '',
                          height: _profile.height,
                          weight: _profile.weight,
                          allergies: _profile.allergies,
                          existingConditions: _profile.existingConditions,
                          currentMedications: _profile.currentMedications,
                        );
                      });
                    },
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: _heightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Height',
                      suffixText: 'cm',
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  TextField(
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Weight',
                      suffixText: 'kg',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          _sectionTitle('Medical Information'),

          _listSection('Allergies', _profile.allergies),

          const SizedBox(height: 12),

          _listSection('Existing Conditions', _profile.existingConditions),

          const SizedBox(height: 12),

          _listSection('Current Medications', _profile.currentMedications),

          const SizedBox(height: 28),

          ElevatedButton.icon(
            onPressed: _isSaving ? null : _saveProfile,
            icon: _isSaving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_isSaving ? 'Saving...' : 'Save Health Information'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(double.infinity, 54),
            ),
          ),

          const SizedBox(height: 24),

          const AvSafetyDisclaimer(),

          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

class _AddHealthListItemDialog extends StatefulWidget {
  final String title;

  const _AddHealthListItemDialog({required this.title});

  @override
  State<_AddHealthListItemDialog> createState() =>
      _AddHealthListItemDialogState();
}

class _AddHealthListItemDialogState extends State<_AddHealthListItemDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add ${widget.title}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 200,
        decoration: InputDecoration(
          hintText: 'Enter ${widget.title}',
          border: const OutlineInputBorder(),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            final text = _controller.text.trim();

            if (text.isNotEmpty) {
              Navigator.pop(context, text);
            }
          },
          child: const Text('Add'),
        ),
      ],
    );
  }
}
