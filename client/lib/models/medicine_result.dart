class MedicineResult {
  final String identificationStatus;
  final String identifiedMedicine;
  final Map<String, dynamic> medicineInfo;
  final String disclaimer;

  const MedicineResult({
    required this.identificationStatus,
    required this.identifiedMedicine,
    required this.medicineInfo,
    required this.disclaimer,
  });

  factory MedicineResult.fromJson(Map<String, dynamic> json) {
    final status = json['identificationStatus'];
    final name = json['identifiedMedicine'];
    final info = json['medicineInfo'];
    final disclaimer = json['disclaimer'];
    if (!const {'identified', 'uncertain', 'not_medicine'}.contains(status) ||
        name is! String ||
        info is! Map ||
        disclaimer is! String) {
      throw const FormatException('Invalid medicine result.');
    }
    return MedicineResult(
      identificationStatus: status as String,
      identifiedMedicine: name,
      medicineInfo: Map<String, dynamic>.from(info),
      disclaimer: disclaimer,
    );
  }
}

class MedicineHistoryRecord {
  final String lookupId;
  final String? filePath;
  final String? imageUrl;
  final String identificationStatus;
  final String identifiedMedicine;
  final Map<String, dynamic> medicineInfo;
  final String disclaimer;
  final DateTime createdAt;

  const MedicineHistoryRecord({
    required this.lookupId,
    required this.filePath,
    required this.imageUrl,
    required this.identificationStatus,
    required this.identifiedMedicine,
    required this.medicineInfo,
    required this.disclaimer,
    required this.createdAt,
  });

  factory MedicineHistoryRecord.fromJson(Map<String, dynamic> json) =>
      MedicineHistoryRecord(
        lookupId: json['lookupId'] as String,
        filePath: json['filePath'] as String?,
        imageUrl: json['imageUrl'] as String?,
        identificationStatus: json['identificationStatus'] as String,
        identifiedMedicine: json['identifiedMedicine'] as String,
        medicineInfo: Map<String, dynamic>.from(json['medicineInfo'] as Map),
        disclaimer: json['disclaimer'] as String,
        createdAt: DateTime.parse(json['createdAt'] as String),
      );
}
