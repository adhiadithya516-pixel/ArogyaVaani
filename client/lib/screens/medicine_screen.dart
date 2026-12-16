import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../config/theme.dart';
import '../l10n/app_localizations.dart';
import '../models/medicine_result.dart';
import '../providers/medicine_provider.dart';
import '../providers/language_provider.dart';
import '../providers/voice_provider.dart';
import '../widgets/common/av_app_bar.dart';
import '../widgets/common/av_bottom_nav.dart';
import '../widgets/common/av_button.dart';
import '../widgets/common/av_card.dart';
import '../widgets/common/av_file_picker.dart';
import '../widgets/medicine_preview.dart';

class MedicineScreen extends StatefulWidget {
  const MedicineScreen({
    super.key,
    this.initialImage,
    this.imageReader,
    this.imagePicker,
  });
  @visibleForTesting
  final XFile? initialImage;
  @visibleForTesting
  final Future<List<int>> Function(XFile image)? imageReader;
  @visibleForTesting
  final Future<XFile?> Function(ImageSource source)? imagePicker;

  @override
  State<MedicineScreen> createState() => _MedicineScreenState();
}

class _MedicineScreenState extends State<MedicineScreen> {
  late XFile? _image = widget.initialImage;
  bool _isReadingImage = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<MedicineProvider>().loadHistory();
    });
  }

  void _selectImage(XFile? image) {
    if (image == null) return;
    setState(() => _image = image);
    context.read<MedicineProvider>().clear();
  }

  Future<void> _identify() async {
    final image = _image;
    if (image == null || _isReadingImage) return;
    setState(() => _isReadingImage = true);
    try {
      final bytes = await (widget.imageReader ??
          (selected) => selected.readAsBytes())(image);
      if (!mounted) return;
      await context.read<MedicineProvider>().identify(bytes, image.name);
    } catch (_) {
      if (mounted) context.read<MedicineProvider>().reportImageReadFailure();
    } finally {
      if (mounted) setState(() => _isReadingImage = false);
    }
  }

  void _navigate(int index) {
    const paths = [
      '/dashboard',
      '/reports',
      '/medicine',
      '/symptoms',
      '/profile',
    ];
    context.go(paths[index]);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.watch<MedicineProvider>();
    final languageCode = context.watch<LanguageProvider>().languageCode;
    final voiceProvider = context.watch<VoiceProvider>();
    return Scaffold(
      appBar: AvAppBar(title: l10n.medicineGuide),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppTheme.pagePadding),
          children: [
            Text(
              l10n.medicineInstruction,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            if (_image case final image?) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(AppTheme.borderRadius),
                child: MedicinePreview(image: image, height: 230),
              ),
              const SizedBox(height: 12),
            ],
            AvFilePicker(
              key: const Key('medicine-image-picker'),
              cameraLabel: l10n.takePhoto,
              galleryLabel: l10n.chooseImage,
              enabled: !provider.isLoading && !_isReadingImage,
              imagePicker: widget.imagePicker,
              onFileSelected: _selectImage,
              onError: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(l10n.imagePickerError)),
                );
              },
            ),
            const SizedBox(height: 12),
            AvButton(
              label:
                  provider.isLoading || _isReadingImage
                      ? l10n.identifying
                      : l10n.identifyMedicine,
              icon: Icons.search_rounded,
              onPressed:
                  _image == null || provider.isLoading || _isReadingImage
                      ? null
                      : _identify,
            ),
            if (provider.isLoading || _isReadingImage) ...[
              const SizedBox(height: 20),
              const Center(child: CircularProgressIndicator()),
            ],
            if (provider.error case final error?) ...[
              const SizedBox(height: 16),
              _MessageCard(
                message: _localizedError(provider.errorCode, error, l10n),
                color: AppTheme.errorColor,
              ),
              const SizedBox(height: 8),
              AvButton(
                key: const Key('medicine-identify-retry'),
                label: l10n.retry,
                icon: Icons.refresh,
                onPressed: _identify,
              ),
            ],
            if (provider.result case final result?) ...[
              const SizedBox(height: 20),
              _ResultCard(
                result: result,
                l10n: l10n,
                isSpeaking: voiceProvider.isSpeaking,
                onSpeak: () async {
                  if (voiceProvider.isSpeaking) {
                    try {
                      await voiceProvider.stopSpeaking();
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(l10n.voiceUnavailable)),
                        );
                      }
                    }
                    return;
                  }
                  final details = result.medicineInfo.entries
                      .where((entry) => entry.value != null)
                      .map((entry) => '${entry.key}: ${entry.value}')
                      .join('. ');
                  final text = [
                    result.identificationStatus == 'identified'
                        ? result.identifiedMedicine
                        : result.identificationStatus == 'uncertain'
                        ? l10n.medicineUncertain
                        : l10n.notMedicine,
                    if (details.isNotEmpty) details,
                    l10n.medicineDisclaimer,
                  ].join('. ');
                  try {
                    await voiceProvider.speak(text, languageCode: languageCode);
                  } catch (_) {
                    try {
                      await voiceProvider.stopSpeaking();
                    } catch (_) {}
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(l10n.voiceUnavailable)),
                      );
                    }
                  }
                },
              ),
            ],
            const SizedBox(height: 24),
            _HistorySection(provider: provider, l10n: l10n),
          ],
        ),
      ),
      bottomNavigationBar: AvBottomNav(currentIndex: 2, onTap: _navigate),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.l10n,
    required this.isSpeaking,
    required this.onSpeak,
  });
  final MedicineResult result;
  final AppLocalizations l10n;
  final bool isSpeaking;
  final VoidCallback onSpeak;

  @override
  Widget build(BuildContext context) {
    final identified = result.identificationStatus == 'identified';
    final message = switch (result.identificationStatus) {
      'identified' => l10n.medicineIdentified,
      'uncertain' => l10n.medicineUncertain,
      _ => l10n.notMedicine,
    };
    return AvCard(
      backgroundColor: AppTheme.primarySurface,
      borderColor: AppTheme.primaryColor,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  message,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              IconButton(
                key: const Key('medicine-read-aloud'),
                tooltip: isSpeaking ? l10n.stopReading : l10n.readAloud,
                onPressed: onSpeak,
                icon: Icon(
                  isSpeaking
                      ? Icons.stop_circle_rounded
                      : Icons.volume_up_rounded,
                ),
              ),
            ],
          ),
          if (identified) ...[
            const SizedBox(height: 8),
            Text(
              result.identifiedMedicine,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            for (final entry in result.medicineInfo.entries)
              if (entry.value != null && entry.value.toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('${_label(entry.key)}: ${entry.value}'),
                ),
          ],
          const SizedBox(height: 16),
          Text(
            l10n.medicineDisclaimer,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }

  String _label(String key) => key.isEmpty ? key : key
      .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[1]}')
      .replaceFirst(key[0], key[0].toUpperCase());
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.provider, required this.l10n});
  final MedicineProvider provider;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(
              l10n.medicineHistory,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(
            key: const Key('medicine-history-refresh'),
            tooltip: l10n.refresh,
            onPressed: provider.isHistoryLoading ? null : provider.loadHistory,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      if (provider.isHistoryLoading)
        const Center(
          child: CircularProgressIndicator(key: Key('history-loading')),
        )
      else if (provider.historyErrorCode != null)
        Column(
          children: [
            Text(_localizedError(provider.historyErrorCode, '', l10n)),
            TextButton(
              key: const Key('medicine-history-retry'),
              onPressed: provider.loadHistory,
              child: Text(l10n.retry),
            ),
          ],
        )
      else if (provider.history.isEmpty)
        Text(l10n.historyEmpty, key: const Key('history-empty'))
      else
        for (final record in provider.history)
          Card(
            child: ExpansionTile(
              key: Key('medicine-history-${record.lookupId}'),
              leading:
                  record.imageUrl == null
                      ? const Icon(Icons.medication_outlined)
                      : Image.network(
                        record.imageUrl!,
                        width: 48,
                        height: 48,
                        fit: BoxFit.cover,
                        errorBuilder:
                            (_, __, ___) =>
                                const Icon(Icons.medication_outlined),
                      ),
              title: Text(
                record.identificationStatus == 'identified'
                    ? record.identifiedMedicine
                    : record.identificationStatus == 'uncertain'
                    ? l10n.medicineUncertain
                    : l10n.notMedicine,
              ),
              subtitle: Text(
                DateFormat.yMMMd(
                  Localizations.localeOf(context).toString(),
                ).add_jm().format(record.createdAt.toLocal()),
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (record.identificationStatus == 'identified')
                        for (final entry in record.medicineInfo.entries)
                          if (entry.value != null && entry.value.toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text('${_historyLabel(entry.key)}: ${entry.value}'),
                            ),
                      const SizedBox(height: 8),
                      Text(record.disclaimer),
                    ],
                  ),
                ),
              ],
            ),
          ),
    ],
  );
}

String _localizedError(
  String? code,
  String fallback,
  AppLocalizations l10n,
) => switch (code) {
  'auth' ||
  'AUTH_TOKEN_MISSING' ||
  'AUTH_TOKEN_INVALID' ||
  'AUTH_TOKEN_EXPIRED' => l10n.medicineErrorAuth,
  'image_read_failed' => l10n.imageReadError,
  'INVALID_MEDICINE_IMAGE' ||
  'INVALID_IMAGE_CONTENT' ||
  'UNSUPPORTED_IMAGE_TYPE' ||
  'IMAGE_TOO_LARGE' ||
  'IMAGE_REQUIRED' ||
  'INVALID_FILE_FIELD' => l10n.medicineErrorImage,
  'MEDICINE_IMAGE_UPLOAD_FAILED' => l10n.medicineErrorUpload,
  'timeout' => l10n.medicineErrorTimeout,
  'connection' => l10n.medicineErrorConnection,
  'invalid_response' ||
  'MEDICINE_ANALYSIS_INVALID' ||
  'MEDICINE_STORAGE_INVALID_RESPONSE' => l10n.medicineErrorResponse,
  'MEDICINE_HISTORY_FETCH_FAILED' => l10n.historyError,
  _ =>
    code == null && fallback.isNotEmpty ? fallback : l10n.medicineErrorService,
};

String _historyLabel(String key) => key.isEmpty ? key : key
    .replaceAllMapped(RegExp(r'([A-Z])'), (match) => ' ${match[1]}')
    .replaceFirst(key[0], key[0].toUpperCase());

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.message, required this.color});
  final String message;
  final Color color;
  @override
  Widget build(BuildContext context) => AvCard(
    borderColor: color,
    child: Text(message, style: TextStyle(color: color, fontSize: 17)),
  );
}
