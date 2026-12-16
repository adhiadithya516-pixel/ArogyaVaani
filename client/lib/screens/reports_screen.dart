import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/medical_report.dart';
import '../services/report_api_service.dart';
import '../widgets/common/av_bottom_nav.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final ReportApiService _apiService = ReportApiService();
  final ImagePicker _picker = ImagePicker();

  bool _isKannada = false;
  bool _isUploading = false;
  bool _isOpeningOriginal = false;
  bool _isHistoryLoading = true;

  String? _errorMessage;
  String? _historyErrorMessage;
  String? _deletingReportId;

  Uint8List? _selectedImageBytes;
  String? _selectedPdfName;

  MedicalReport? _currentReport;
  List<MedicalReport> _savedReports = [];

  @override
  void initState() {
    super.initState();
    _loadReportHistory();
  }

  Future<void> _loadReportHistory() async {
    setState(() {
      _isHistoryLoading = true;
      _historyErrorMessage = null;
    });

    try {
      final reports = await _apiService.fetchUserReports();
      if (!mounted) return;
      setState(() {
        _savedReports = reports;
        _isHistoryLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isHistoryLoading = false;
        _historyErrorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _pickAndAnalyzeImage(ImageSource source) async {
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
      if (!lowerName.endsWith('.jpg') &&
          !lowerName.endsWith('.jpeg') &&
          !lowerName.endsWith('.png')) {
        setState(() {
          _errorMessage = 'Please select a JPEG, PNG, or PDF medical report.';
        });
        return;
      }

      final mimeType = lowerName.endsWith('.png') ? 'image/png' : 'image/jpeg';

      setState(() {
        _selectedImageBytes = bytes;
        _selectedPdfName = null;
        _isUploading = true;
      });

      final report = await _apiService.uploadReport(
        fileBytes: bytes,
        fileName: pickedFile.name,
        mimeType: mimeType,
      );

      if (!mounted) return;
      setState(() {
        _currentReport = report;
        _isUploading = false;
      });
      await _loadReportHistory();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _pickAndAnalyzePdf() async {
    setState(() {
      _errorMessage = null;
    });

    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final picked = result.files.first;
      final bytes = picked.bytes;
      if (bytes == null || bytes.isEmpty) {
        setState(() {
          _errorMessage = 'Unable to read the selected PDF file.';
        });
        return;
      }

      setState(() {
        _selectedImageBytes = null;
        _selectedPdfName = picked.name;
        _isUploading = true;
      });

      final report = await _apiService.uploadReport(
        fileBytes: bytes,
        fileName: picked.name,
        mimeType: 'application/pdf',
      );

      if (!mounted) return;
      setState(() {
        _currentReport = report;
        _isUploading = false;
      });
      await _loadReportHistory();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUploading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _selectSavedReport(MedicalReport report) async {
    setState(() {
      _errorMessage = null;
      _selectedImageBytes = null;
      _selectedPdfName = report.isPdf ? report.fileName : null;
      _currentReport = report;
    });
  }

  Future<void> _viewOriginalReport(MedicalReport report) async {
    if (report.isDemo) {
      _showSnackBar('Sample demo reports do not have a stored file.');
      return;
    }

    setState(() {
      _isOpeningOriginal = true;
      _errorMessage = null;
    });

    try {
      final freshReport =
          await _apiService.fetchReportWithFreshSignedUrl(report.id);
      final url = freshReport.signedUrl;

      if (url == null || url.isEmpty) {
        throw Exception('Secure report link expired or unavailable. Please try again.');
      }

      final uri = Uri.tryParse(url);
      if (uri == null) {
        throw Exception('Received an invalid report download link.');
      }

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        throw Exception(
          'Unable to open the original document. Link may have expired; tap again to refresh.',
        );
      }

      if (!mounted) return;
      setState(() {
        _currentReport = freshReport;
        _isOpeningOriginal = false;
      });
    } catch (e) {
      if (!mounted) return;
      final cleanError = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _isOpeningOriginal = false;
        _errorMessage = cleanError;
      });
      _showSnackBar(cleanError);
    }
  }

  Future<void> _confirmAndDeleteReport(MedicalReport report) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_isKannada ? 'ವರದಿಯನ್ನು ಅಳಿಸುವುದೇ?' : 'Delete Medical Report?'),
        content: Text(
          _isKannada
              ? 'ಈ ವರದಿ ಮತ್ತು ಮೂಲ ಫೈಲ್ ಶಾಶ್ವತವಾಗಿ ಅಳಿಸಲ್ಪಡುತ್ತದೆ. ಮುಂದುವರಿಸುವುದೇ?'
              : 'This will permanently delete "" and its original stored file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(_isKannada ? 'ರದ್ದುಮಾಡಿ' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade700,
              foregroundColor: Colors.white,
            ),
            child: Text(_isKannada ? 'ಅಳಿಸಿ' : 'Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() {
      _deletingReportId = report.id;
      _errorMessage = null;
    });

    try {
      await _apiService.deleteReport(report.id);
      if (!mounted) return;

      setState(() {
        _deletingReportId = null;
        if (_currentReport?.id == report.id) {
          _currentReport = null;
          _selectedImageBytes = null;
          _selectedPdfName = null;
        }
      });

      _showSnackBar(
        _isKannada ? 'ವರದಿಯನ್ನು ಅಳಿಸಲಾಗಿದೆ.' : 'Report deleted successfully.',
      );
      await _loadReportHistory();
    } catch (e) {
      if (!mounted) return;
      final cleanError = e.toString().replaceFirst('Exception: ', '');
      setState(() {
        _deletingReportId = null;
        _errorMessage = cleanError;
      });
      _showSnackBar(cleanError);
    }
  }

  void _loadDemoPreview() {
    setState(() {
      _errorMessage = null;
      _selectedImageBytes = null;
      _selectedPdfName = null;
      _currentReport = _apiService.getSampleDemoReport();
    });
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

  void _onNavTap(int index) {
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        break;
      case 2:
        context.go('/medicine');
        break;
      case 3:
        context.go('/symptoms');
        break;
      case 4:
        context.go('/profile');
        break;
    }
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
      body: RefreshIndicator(
        onRefresh: _loadReportHistory,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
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
                            ? 'ನಿಮ್ಮ ವೈದ್ಯಕೀಯ ವರದಿಯನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ'
                            : 'Upload Your Lab Report (JPEG, PNG, PDF)',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _isKannada
                            ? 'ವರದಿಯನ್ನು ಸರಳ ಕನ್ನಡ ಮತ್ತು ಇಂಗ್ಲಿಷ್‌ನಲ್ಲಿ ವಿವರಿಸಲಾಗುತ್ತದೆ.'
                            : 'Take a photo, pick an image, or upload a PDF lab report for simple bilingual explanation.',
                        style: const TextStyle(fontSize: 16, height: 1.4),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isUploading
                                  ? null
                                  : () => _pickAndAnalyzeImage(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt, size: 22),
                              label: Text(
                                _isKannada ? 'ಕ್ಯಾಮೆರಾ' : 'Camera',
                                style: const TextStyle(fontSize: 16),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F6B5B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: _isUploading
                                  ? null
                                  : () => _pickAndAnalyzeImage(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library, size: 22),
                              label: Text(
                                _isKannada ? 'ಗ್ಯಾಲರಿ' : 'Gallery',
                                style: const TextStyle(fontSize: 16),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF0F6B5B),
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(vertical: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ElevatedButton.icon(
                        onPressed: _isUploading ? null : _pickAndAnalyzePdf,
                        icon: const Icon(Icons.picture_as_pdf, size: 24),
                        label: Text(
                          _isKannada
                              ? 'PDF ವರದಿ ಆಯ್ಕೆಮಾಡಿ'
                              : 'Select PDF Medical Report',
                          style: const TextStyle(fontSize: 17),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1A5276),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _isUploading ? null : _loadDemoPreview,
                        icon: const Icon(Icons.visibility, size: 22),
                        label: Text(
                          _isKannada
                              ? 'ಮಾದರಿ ವರದಿಯನ್ನು ನೋಡಿ (Demo)'
                              : 'Preview Sample Simplified Report',
                          style: const TextStyle(fontSize: 16),
                        ),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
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
              if (_selectedPdfName != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade200),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.picture_as_pdf, color: Colors.red, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _selectedPdfName!,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_isUploading) ...[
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
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _currentReport!.reportTitle,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF0F6B5B),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: _currentReport!.isDemo
                                    ? Colors.amber.shade100
                                    : Colors.teal.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _currentReport!.isDemo
                                    ? 'DEMO'
                                    : _currentReport!.fileTypeLabel,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: _currentReport!.isDemo
                                      ? Colors.amber.shade900
                                      : const Color(0xFF0F6B5B),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!_currentReport!.isDemo) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _isOpeningOriginal
                                    ? null
                                    : () => _viewOriginalReport(_currentReport!),
                                icon: _isOpeningOriginal
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : const Icon(Icons.open_in_new, size: 18),
                                label: Text(
                                  _isKannada
                                      ? 'ಮೂಲ ವರದಿ ತೆರೆಯಿರಿ'
                                      : 'View Original Report',
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: _deletingReportId == _currentReport!.id
                                    ? null
                                    : () => _confirmAndDeleteReport(_currentReport!),
                                icon: const Icon(Icons.delete_outline,
                                    size: 18, color: Colors.red),
                                label: Text(
                                  _isKannada ? 'ಅಳಿಸಿ' : 'Delete Report',
                                  style: const TextStyle(color: Colors.red),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 14),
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
                                          ' • ',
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
                                '• ',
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
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isKannada ? 'ಉಳಿಸಿದ ವರದಿಗಳು' : 'Saved Report History',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: _isHistoryLoading ? null : _loadReportHistory,
                    tooltip: 'Refresh Reports',
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (_isHistoryLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_historyErrorMessage != null)
                Card(
                  color: Colors.red.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _historyErrorMessage!,
                          style: TextStyle(color: Colors.red.shade900, fontSize: 15),
                        ),
                        const SizedBox(height: 10),
                        ElevatedButton.icon(
                          onPressed: _loadReportHistory,
                          icon: const Icon(Icons.refresh, size: 18),
                          label: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                )
              else if (_savedReports.isEmpty)
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      _isKannada
                          ? 'ಇನ್ನೂ ಯಾವುದೇ ವರದಿಗಳನ್ನು ಉಳಿಸಲಾಗಿಲ್ಲ. ಮೇಲೆ ವರದಿಯನ್ನು ಅಪ್‌ಲೋಡ್ ಮಾಡಿ.'
                          : 'No saved medical reports yet. Upload an image or PDF report above to get started.',
                      style: const TextStyle(fontSize: 16, color: Colors.black54),
                    ),
                  ),
                )
              else
                ..._savedReports.map(
                  (report) => Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFF0F6B5B).withValues(alpha: 0.12),
                        child: Icon(
                          report.isPdf ? Icons.picture_as_pdf : Icons.image,
                          color: const Color(0xFF0F6B5B),
                        ),
                      ),
                      title: Text(
                        report.reportTitle,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          ' • ',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ),
                      onTap: () => _selectSavedReport(report),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: 'View Original Report',
                            icon: const Icon(Icons.open_in_new,
                                color: Color(0xFF0F6B5B)),
                            onPressed: _isOpeningOriginal
                                ? null
                                : () => _viewOriginalReport(report),
                          ),
                          IconButton(
                            tooltip: 'Delete Report',
                            icon: _deletingReportId == report.id
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.delete_outline,
                                    color: Colors.red),
                            onPressed: _deletingReportId == report.id
                                ? null
                                : () => _confirmAndDeleteReport(report),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: AvBottomNav(
        currentIndex: 1,
        onTap: _onNavTap,
      ),
    );
  }
}