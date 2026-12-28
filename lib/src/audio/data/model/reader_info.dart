part of '../../audio.dart';

/// موديل لبيانات القارئ
class ReaderInfo {
  /// رقم تعريف القارئ
  final int index;

  /// اسم القارئ بالعربية
  final String name;

  /// مسار اسم القارئ في الرابط
  final String readerNamePath;

  /// رابط المصدر الأساسي للصوتيات
  final String url;

  /// رابط ملف الآية إذا كان ترقيم المصدر يخالف ترقيم الرواية في بعض السور.
  /// يستقبل المسار المعتاد (`readerNamePath/SSSAAA.mp3`) ويُرجع الرابط كاملًا.
  final String Function(ReaderInfo reader, String fileName)? ayahUrlBuilder;

  /// أرقام السور التي لا تسجيل لها عند هذا القارئ.
  final Set<int> missingSurahs;

  const ReaderInfo({
    required this.index,
    required this.name,
    required this.readerNamePath,
    required this.url,
    this.ayahUrlBuilder,
    this.missingSurahs = const {},
  });

  /// هل للقارئ تسجيل لهذه السورة؟
  bool hasSurah(int surahNumber) => !missingSurahs.contains(surahNumber);

  /// رابط ملف آية من مساره.
  String ayahUrl(String fileName) =>
      ayahUrlBuilder?.call(this, fileName) ?? '$url$fileName';

  /// إنشاء كائن من Map
  factory ReaderInfo.fromMap(Map<String, dynamic> map) {
    return ReaderInfo(
      index: map['index'] as int,
      name: map['name'] as String,
      readerNamePath: map['readerNamePath'] as String,
      url: map['url'] as String,
      missingSurahs: {...?(map['missingSurahs'] as List?)?.cast<int>()},
    );
  }

  /// تحويل الكائن إلى Map
  Map<String, dynamic> toMap() {
    return {
      'index': index,
      'name': name,
      'readerNamePath': readerNamePath,
      'url': url,
      if (missingSurahs.isNotEmpty) 'missingSurahs': [...missingSurahs],
    };
  }

  /// نسخ الكائن مع تعديل بعض الحقول
  ReaderInfo copyWith({
    int? index,
    String? name,
    String? readerNamePath,
    String? url,
    Set<int>? missingSurahs,
  }) {
    return ReaderInfo(
      index: index ?? this.index,
      name: name ?? this.name,
      readerNamePath: readerNamePath ?? this.readerNamePath,
      url: url ?? this.url,
      ayahUrlBuilder: ayahUrlBuilder,
      missingSurahs: missingSurahs ?? this.missingSurahs,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ReaderInfo &&
        other.index == index &&
        other.name == name &&
        other.readerNamePath == readerNamePath &&
        other.url == url;
  }

  @override
  int get hashCode {
    return Object.hash(index, name, readerNamePath, url);
  }

  @override
  String toString() {
    return 'ReaderInfo(index: $index, name: $name, readerNamePath: $readerNamePath, url: $url)';
  }
}
