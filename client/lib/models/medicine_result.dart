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
        (status == 'identified' && name.trim().isEmpty) ||
        info is! Map ||
        disclaimer is! String ||
        disclaimer.trim().isEmpty) {
      throw const FormatException('Invalid medicine result.');
    }
    final typedInfo = _medicineInfo(info);
    return MedicineResult(
      identificationStatus: status,
      identifiedMedicine: name,
      medicineInfo: typedInfo,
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

  factory MedicineHistoryRecord.fromJson(Map<String, dynamic> json) {
    final lookupId = json['lookupId'];
    final filePath = json['filePath'];
    final imageUrl = json['imageUrl'];
    final status = json['identificationStatus'];
    final name = json['identifiedMedicine'];
    final info = json['medicineInfo'];
    final disclaimer = json['disclaimer'];
    final createdAt = json['createdAt'];
    if (lookupId is! String || lookupId.trim().isEmpty ||
        !const {'identified', 'uncertain', 'not_medicine'}.contains(status) ||
        name is! String ||
        (status == 'identified' && name.trim().isEmpty) ||
        info is! Map || disclaimer is! String || disclaimer.trim().isEmpty ||
        createdAt is! String) {
      throw const FormatException('Invalid medicine history record.');
    }
    final parsedDate = DateTime.tryParse(createdAt);
    if (parsedDate == null) {
      throw const FormatException('Invalid medicine history record.');
    }
    return MedicineHistoryRecord(
      lookupId: lookupId,
      filePath: _optionalString(filePath),
      imageUrl: _optionalString(imageUrl),
      identificationStatus: status,
      identifiedMedicine: name,
      medicineInfo: _medicineInfo(info),
      disclaimer: disclaimer,
      createdAt: parsedDate,
    );
  }

  static List<MedicineHistoryRecord> parseList(Object? value) {
    if (value is! List) {
      throw const FormatException('Invalid medicine history response.');
    }
    return value.map((record) {
      if (record is! Map<String, dynamic>) {
        throw const FormatException('Invalid medicine history record.');
      }
      return MedicineHistoryRecord.fromJson(record);
    }).toList(growable: false);
  }
}

Map<String, dynamic> _medicineInfo(Map info) {
  if (info.keys.any((key) => key is! String) ||
      info.values.any((value) => !_isJsonValue(value))) {
    throw const FormatException('Invalid medicine information.');
  }
  return Map<String, dynamic>.from(info);
}

bool _isJsonValue(Object? value) {
  if (value == null || value is String || value is bool || value is num) {
    return true;
  }
  if (value is List) return value.every(_isJsonValue);
  if (value is Map) {
    return value.keys.every((key) => key is String) &&
        value.values.every(_isJsonValue);
  }
  return false;
}

String? _optionalString(Object? value) {
  if (value == null) return null;
  if (value is String) return value;
  throw const FormatException('Invalid medicine history record.');
}
