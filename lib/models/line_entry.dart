class LineEntry {
  final String dateKey;
  final String text;
  final String moodId;
  final String? photoPath;
  final int updatedAt;
  final Map<String, dynamic> extra;

  const LineEntry({
    required this.dateKey,
    required this.text,
    this.moodId = 'navy',
    this.photoPath,
    required this.updatedAt,
    this.extra = const {},
  });

  DateTime get date => DateTime.parse(dateKey);

  static String keyOf(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  factory LineEntry.fromJson(Map<String, dynamic> json) {
    final key = json['dateKey'] ?? json['date'];
    if (key is! String || DateTime.tryParse(key) == null) {
      throw const FormatException('A journal entry has an invalid date.');
    }
    return LineEntry(
      dateKey: keyOf(DateTime.parse(key)),
      text: (json['text'] ?? json['sentence'] ?? '').toString(),
      moodId: (json['moodId'] ?? 'navy').toString(),
      photoPath: json['photoPath'] as String?,
      updatedAt: (json['updatedAt'] as num?)?.toInt() ?? 0,
      extra: Map<String, dynamic>.from(json),
    );
  }

  Map<String, dynamic> toJson() => {
    ...extra,
    'dateKey': dateKey,
    'text': text,
    'moodId': moodId,
    'photoPath': photoPath,
    'updatedAt': updatedAt,
  };
}
