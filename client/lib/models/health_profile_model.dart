class HealthProfileModel {
  final String userId;
  final String bloodGroup;
  final double? height;
  final double? weight;
  final List<String> allergies;
  final List<String> existingConditions;
  final List<String> currentMedications;

  const HealthProfileModel({
    this.userId = '',
    this.bloodGroup = '',
    this.height,
    this.weight,
    this.allergies = const [],
    this.existingConditions = const [],
    this.currentMedications = const [],
  });

  factory HealthProfileModel.fromJson(Map<String, dynamic> json) {
    return HealthProfileModel(
      userId: json['userId']?.toString() ?? '',
      bloodGroup: json['bloodGroup']?.toString() ?? '',
      height: _toDouble(json['height']),
      weight: _toDouble(json['weight']),
      allergies: _toStringList(json['allergies']),
      existingConditions: _toStringList(json['existingConditions']),
      currentMedications: _toStringList(json['currentMedications']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'bloodGroup': bloodGroup,
      'height': height,
      'weight': weight,
      'allergies': allergies,
      'existingConditions': existingConditions,
      'currentMedications': currentMedications,
    };
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static List<String> _toStringList(dynamic value) {
    if (value is! List) return const [];

    return value
        .whereType<String>()
        .map((item) => item.trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
}
