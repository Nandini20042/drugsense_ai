class MedicineHistoryModel {
  final int id;
  final int userId;
  final String medicineName;
  final String description;
  final DateTime searchedAt;

  MedicineHistoryModel({
    required this.id,
    required this.userId,
    required this.medicineName,
    required this.description,
    required this.searchedAt,
  });

  factory MedicineHistoryModel.fromJson(Map<String, dynamic> json) {
    return MedicineHistoryModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      medicineName: json['medicine_name'] as String? ?? '',
      description: json['description'] as String? ?? '',
      searchedAt: _parseSqliteDate(json['searched_at'] as String?),
    );
  }
}

DateTime _parseSqliteDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return DateTime.now();
  final normalized = raw.contains('T') ? raw : '${raw.replaceFirst(' ', 'T')}Z';
  return DateTime.tryParse(normalized)?.toLocal() ?? DateTime.now();
}
