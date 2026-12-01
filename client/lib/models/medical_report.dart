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
        .map((item) => ReportFinding.fromJson(item as Map<String, dynamic>))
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
  final int ocrConfidence;
  final LocalizedReportContent english;
  final LocalizedReportContent kannada;
  final String createdAt;

  MedicalReport({
    required this.id,
    required this.reportTitle,
    required this.fileName,
    required this.ocrConfidence,
    required this.english,
    required this.kannada,
    required this.createdAt,
  });

  factory MedicalReport.fromJson(Map<String, dynamic> json) {
    return MedicalReport(
      id: json['id']?.toString() ?? '',
      reportTitle: json['reportTitle']?.toString() ?? 'Medical Report',
      fileName: json['fileName']?.toString() ?? 'report.jpg',
      ocrConfidence: (json['ocrConfidence'] as num?)?.toInt() ?? 0,
      english: LocalizedReportContent.fromJson(
        (json['english'] as Map<String, dynamic>?) ?? {},
      ),
      kannada: LocalizedReportContent.fromJson(
        (json['kannada'] as Map<String, dynamic>?) ?? {},
      ),
      createdAt: json['createdAt']?.toString() ?? '',
    );
  }
}
