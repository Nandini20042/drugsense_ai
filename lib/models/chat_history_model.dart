class ChatHistoryModel {
  final int id;
  final int userId;
  final String question;
  final String answer;
  final DateTime createdAt;

  ChatHistoryModel({
    required this.id,
    required this.userId,
    required this.question,
    required this.answer,
    required this.createdAt,
  });

  factory ChatHistoryModel.fromJson(Map<String, dynamic> json) {
    return ChatHistoryModel(
      id: (json['id'] as num).toInt(),
      userId: (json['user_id'] as num).toInt(),
      question: json['question'] as String? ?? '',
      answer: json['answer'] as String? ?? '',
      createdAt: _parseSqliteDate(json['created_at'] as String?),
    );
  }
}

DateTime _parseSqliteDate(String? raw) {
  if (raw == null || raw.trim().isEmpty) return DateTime.now();
  final normalized = raw.contains('T') ? raw : '${raw.replaceFirst(' ', 'T')}Z';
  return DateTime.tryParse(normalized)?.toLocal() ?? DateTime.now();
}
