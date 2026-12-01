import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../models/medical_report.dart';
import '../services/report_api_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportApiService _apiService = ReportApiService();
  final ImagePicker _picker = ImagePicker();

  bool _isKannada = false;
  bool _isLoading = false;
  String? _errorMessage;
  Uint8List? _selectedImageBytes;
  MedicalReport? _currentReport;

  Future<void> _pickAndAnalyze(ImageSource source) async {
    setState(() {
      _errorMessage = null;
    });

    try {
      final XFile? pickedFile = await _picker.pickImage(
        source: source,
        maxWidth: 1800,
        imageQuality: 85,
      );

      if (pickedFile == null) return;

      final bytes = await pickedFile.readAsBytes();
      final lowerName = pickedFile.name.toLowerCase();
      final mimeType = lowerName.endsWith('.png') ? 'image/png' : 'image/jpeg';

      setState(() {
        _selectedImageBytes = bytes;
        _isLoading = true;
      });

      final report = await _apiService.uploadReport(
        imageBytes: bytes,
        fileName: pickedFile.name,
        mimeType: mimeType,
      );

      if (!mounted) return;
      setState(() {
        _currentReport = report;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _loadDemoPreview() {
    setState(() {
      _errorMessage = null;
      _selectedImageBytes = null;
      _currentReport = _apiService.getSampleDemoReport();
    });
  }

  Color _statusColor(String status) {
    final s = status.toLowerCase();
    if (s.contains('high') || s.contains('low')) {
      return Colors.orange.shade800;
    }
    if (s.contains('normal')) {
      return Colors.green.shade700;
    }
    return Colors.blueGrey.shade700;
  }

  @override
  Widget build(BuildContext context) {
    final localized = _currentReport == null
        ? null
        : (_isKannada ? _currentReport!.kannada : _currentReport!.english);

    return Scaffold(
      backgroundColor: const Color(0xFFF6F9F8),
      appBar: AppBar(
        title: Text(
          _isKannada ? 'ವೈದ್ಯಕೀಯ ವರದಿಗಳು' : 'Medical Reports',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF0F6B5B),
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: SegmentedButton<bool>(
              style: SegmentedButton.styleFrom(
                backgroundColor: Colors.white24,
                selectedBackgroundColor: Colors.white,
                selectedForegroundColor: const Color(0xFF0F6B5B),
                foregroundColor: Colors.white,
              ),
              segments: const [
                ButtonSegment<bool>(value: false, label: Text('English')),
                ButtonSegment<bool>(value: true, label: Text('ಕನ್ನಡ')),
              ],
              selected: {_isKannada},
              onSelectionChanged: (selection) {
                setState(() => _isKannada = selection.first);
              },
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _isKannada
                          ? 'ನಿಮ್ಮ ವೈದ್ಯಕೀಯ ವರದಿಯ ಫೋಟೋ ಅಪ್‌ಲೋಡ್ ಮಾಡಿ'
                          : 'Upload Your Lab Report or Prescription',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _isKannada
                          ? 'ವರದಿಯನ್ನು ಸರಳ ಕನ್ನಡ ಮತ್ತು ಇಂಗ್ಲಿಷ್‌ನಲ್ಲಿ ವಿವರಿಸಲಾಗುತ್ತದೆ.'
                          : 'We extract the text and explain your results in simple language.',
                      style: const TextStyle(fontSize: 16, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: _isLoading
                          ? null
                          : () => _pickAndAnalyze(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library, size: 26),
                      label: Text(
                        _isKannada
                            ? 'ಗ್ಯಾಲರಿಯಿಂದ ಆಯ್ಕೆಮಾಡಿ'
                            : 'Choose Report Image',
                        style: const TextStyle(fontSize: 18),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F6B5B),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _isLoading ? null : _loadDemoPreview,
                      icon: const Icon(Icons.visibility, size: 22),
                      label: Text(
                        _isKannada
                            ? 'ಮಾದರಿ ವರದಿಯನ್ನು ನೋಡಿ (Demo)'
                            : 'Preview Sample Simplified Report',
                        style: const TextStyle(fontSize: 16),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_selectedImageBytes != null) ...[
              const SizedBox(height: 16),
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  _selectedImageBytes!,
                  height: 200,
                  fit: BoxFit.cover,
                ),
              ),
            ],
            if (_isLoading) ...[
              const SizedBox(height: 24),
              const Center(child: CircularProgressIndicator()),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  _isKannada
                      ? 'ವರದಿಯನ್ನು ಓದಲಾಗುತ್ತಿದೆ...'
                      : 'Reading and simplifying your report...',
                  style: const TextStyle(fontSize: 17),
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(fontSize: 16, color: Colors.red.shade900),
                ),
              ),
            ],
            if (_currentReport != null && localized != null) ...[
              const SizedBox(height: 20),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentReport!.reportTitle,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F6B5B),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        localized.summary,
                        style: const TextStyle(fontSize: 18, height: 1.5),
                      ),
                      if (localized.keyFindings.isNotEmpty) ...[
                        const Divider(height: 28),
                        Text(
                          _isKannada ? 'ಪ್ರಮುಖ ಅಂಶಗಳು' : 'Key Findings',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ...localized.keyFindings.map(
                          (item) => Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.parameter,
                                        style: const TextStyle(
                                          fontSize: 17,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: _statusColor(item.status),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        '${item.value} • ${item.status}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  item.explanation,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      if (localized.nextSteps.isNotEmpty) ...[
                        const Divider(height: 28),
                        Text(
                          _isKannada ? 'ಮುಂದಿನ ಸಲಹೆಗಳು' : 'Next Steps',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...localized.nextSteps.map(
                          (step) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: Text(
                              '• $step',
                              style: const TextStyle(fontSize: 16, height: 1.4),
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.amber.shade400),
                        ),
                        child: Text(
                          localized.disclaimer,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
