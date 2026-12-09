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
    final findingsList = (json['keyFindings'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ReportFinding.fromJson)
        .toList();

    final stepsList = (json['nextSteps'] as List<dynamic>? ?? [])
        .map((item) => item.toString())
        .toList();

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
  final int ocrConfidence;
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
    required this.ocrConfidence,
    required this.english,
    required this.kannada,
    required this.createdAt,
    this.isDemo = false,
  });

  bool get isPdf => mimeType.toLowerCase() == 'application/pdf';

  factory MedicalReport.fromJson(
    Map<String, dynamic> json, {
    bool isDemo = false,
  }) {
    return MedicalReport(
      id: json['id']?.toString() ?? '',
      reportTitle: json['reportTitle']?.toString() ?? 'Medical Report',
      fileName: json['fileName']?.toString() ?? 'report',
      mimeType: json['mimeType']?.toString() ?? 'image/jpeg',
      filePath: json['filePath']?.toString(),
      signedUrl: json['signedUrl']?.toString(),
      ocrConfidence: (json['ocrConfidence'] as num?)?.toInt() ?? 0,
      english: LocalizedReportContent.fromJson(
        (json['english'] as Map<String, dynamic>?) ?? {},
      ),
      kannada: LocalizedReportContent.fromJson(
        (json['kannada'] as Map<String, dynamic>?) ?? {},
      ),
      createdAt: json['createdAt']?.toString() ?? '',
      isDemo: isDemo,
    );
  }
}
