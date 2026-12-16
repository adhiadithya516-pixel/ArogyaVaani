class ReportFinding {
  final String parameter;
  final String value;
  final String status;
  final String explanation;

  ReportFinding({
    required this.parameter,
    required this.value,
    required this.status,
    required this.explanation,
  });

  factory ReportFinding.fromJson(Map<String, dynamic> json) {
    return ReportFinding(
      parameter: json['parameter']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
      status: json['status']?.toString() ?? 'Needs Review',
      explanation: json['explanation']?.toString() ?? '',
    );
  }
}

class LocalizedReportContent {
  final String summary;
  final List<ReportFinding> keyFindings;
  final List<String> nextSteps;
  final String disclaimer;

  LocalizedReportContent({
    required this.summary,
    required this.keyFindings,
    required this.nextSteps,
    required this.disclaimer,
  });

  factory LocalizedReportContent.fromJson(Map<String, dynamic> json) {
    final rawFindings = json['keyFindings'];
    final findingsList = rawFindings is List
        ? rawFindings
            .whereType()
            .map((e) => ReportFinding.fromJson(Map<String, dynamic>.from(e)))
            .toList()
        : List<ReportFinding>.empty();

    final rawSteps = json['nextSteps'];
    final stepsList = rawSteps is List
        ? rawSteps.map((item) => item.toString()).toList()
        : List<String>.empty();

    return LocalizedReportContent(
      summary: json['summary']?.toString() ?? '',
      keyFindings: findingsList,
      nextSteps: stepsList,
      disclaimer: json['disclaimer']?.toString() ?? '',
    );
  }
}

class MedicalReport {
  final String id;
  final String reportTitle;
  final String fileName;
  final String mimeType;
  final String? filePath;
  final String? signedUrl;
  final int? ocrConfidence;
  final LocalizedReportContent english;
  final LocalizedReportContent kannada;
  final String createdAt;
  final bool isDemo;

  MedicalReport({
    required this.id,
    required this.reportTitle,
    required this.fileName,
    this.mimeType = 'image/jpeg',
    this.filePath,
    this.signedUrl,
    this.ocrConfidence,
    required this.english,
    required this.kannada,
    required this.createdAt,
    this.isDemo = false,
  });

  bool get isPdf => mimeType.toLowerCase() == 'application/pdf';

  String get fileTypeLabel {
    final lower = mimeType.toLowerCase();
    if (lower == 'application/pdf') return 'PDF';
    if (lower == 'image/png') return 'PNG';
    return 'JPEG';
  }

  String get formattedDate {
    if (createdAt.isEmpty) return 'Unknown date';
    final parsed = DateTime.tryParse(createdAt)?.toLocal();
    if (parsed == null) return createdAt;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final day = parsed.day.toString().padLeft(2, '0');
    final month = months[parsed.month - 1];
    final year = parsed.year;
    final hour = parsed.hour.toString().padLeft(2, '0');
    final minute = parsed.minute.toString().padLeft(2, '0');
    return '$day $month $year, $hour:$minute';
  }

  factory MedicalReport.fromJson(
    Map<String, dynamic> json, {
    bool isDemo = false,
  }) {
    final engMap = json['english'] is Map
        ? Map<String, dynamic>.from(json['english'] as Map)
        : Map<String, dynamic>.identity();
    final knMap = json['kannada'] is Map
        ? Map<String, dynamic>.from(json['kannada'] as Map)
        : Map<String, dynamic>.identity();

    return MedicalReport(
      id: json['id']?.toString() ?? '',
      reportTitle: json['reportTitle']?.toString() ?? 'Medical Report',
      fileName: json['fileName']?.toString() ?? 'report',
      mimeType: json['mimeType']?.toString() ?? 'image/jpeg',
      filePath: json['filePath']?.toString(),
      signedUrl: json['signedUrl']?.toString(),
      ocrConfidence: (json['ocrConfidence'] as num?)?.toInt(),
      english: LocalizedReportContent.fromJson(engMap),
      kannada: LocalizedReportContent.fromJson(knMap),
      createdAt: json['createdAt']?.toString() ?? '',
      isDemo: isDemo,
    );
  }
}