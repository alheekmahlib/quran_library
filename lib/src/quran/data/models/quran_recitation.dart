part of '/quran.dart';

/// Data source types for Quran data
enum DataSourceType {
  /// Data from local asset JSON file
  local,

  /// Data from remote URL
  remote,

  /// Data requires downloaded fonts (special case for Mushaf fonts)
  downloaded,
}

/// Data source configuration for Quran recitations
class DataSource {
  final DataSourceType type;
  final String? localPath;
  final String? url;

  const DataSource.local(String path)
      : type = DataSourceType.local,
        localPath = path,
        url = null;

  const DataSource.remote(String remoteUrl)
      : type = DataSourceType.remote,
        localPath = null,
        url = remoteUrl;

  const DataSource.downloaded()
      : type = DataSourceType.downloaded,
        localPath = null,
        url = null;
}

/// Quran recitation types with their configurations
enum QuranRecitation {
  /// حفص - الخط الأساسي
  // hafs(
  //   recitationIndex: 0,
  //   arabicName: 'الخط الأساسي (حفص)',
  //   englishName: 'Hafs',
  //   fontFamily: 'hafs',
  //   dataSource: DataSource.local('quran_hafs.json'),
  // ),

  /// حفص - خط المصحف (requires download)
  // hafsMushaf(
  //   recitationIndex: 1,
  //   arabicName: 'خط المصحف (حفص)',
  //   englishName: 'Hafs Mushaf',
  //   fontFamily: 'hafs',
  //   dataSource: DataSource.downloaded(),
  // ),

  /// حفص - خط المصحف (مضمّن في assets)
  hafsMushafTajweed(
    recitationIndex: 0,
    arabicName: 'خط المصحف (حفص)',
    englishName: 'Hafs Mushaf',
    fontFamily: 'p',
    dataSource: DataSource.local('bundled'),
  ),

  /// ورش عن نافع - مصحف المدينة، تُنزَّل ملفاته عند الطلب
  warsh(
    recitationIndex: 2,
    arabicName: 'رواية ورش عن نافع',
    englishName: 'Warsh',
    fontFamily: 'warsh',
    dataSource: DataSource.downloaded(),
  ),

  /// قالون عن نافع - مصحف المدينة، صفحاته مرسومة وتُنزَّل عند الطلب
  qalun(
    recitationIndex: 3,
    arabicName: 'رواية قالون عن نافع',
    englishName: 'Qalun',
    fontFamily: 'qalun',
    dataSource: DataSource.downloaded(),
  ),

  /// شعبة عن عاصم - مصحف المدينة، صفحاته مرسومة وتُنزَّل عند الطلب
  shubah(
    recitationIndex: 4,
    arabicName: 'رواية شعبة عن عاصم',
    englishName: 'Shubah',
    fontFamily: 'shubah',
    dataSource: DataSource.downloaded(),
  ),

  /// الدوري عن أبي عمرو - مصحف المدينة، صفحاته مرسومة وتُنزَّل عند الطلب
  douri(
    recitationIndex: 5,
    arabicName: 'رواية الدوري عن أبي عمرو',
    englishName: 'Al-Douri',
    fontFamily: 'douri',
    dataSource: DataSource.downloaded(),
  );

  const QuranRecitation({
    required this.recitationIndex,
    required this.arabicName,
    required this.englishName,
    required this.fontFamily,
    required this.dataSource,
  });

  /// Index for compatibility with existing font selection system
  final int recitationIndex;

  /// Arabic display name
  final String arabicName;

  /// English display name
  final String englishName;

  /// Font family name to use for this recitation
  final String fontFamily;

  /// Data source configuration
  final DataSource dataSource;

  /// Get recitation by index
  static QuranRecitation fromIndex(int idx) {
    return QuranRecitation.values.firstWhere(
      (r) => r.recitationIndex == idx,
      orElse: () => QuranRecitation.hafsMushafTajweed,
    );
  }

  /// التجويد الملوّن والقراءات العشر والتسميع متاحة لحفص وحدها.
  bool get isHafs => this == QuranRecitation.hafsMushafTajweed;

  /// Check if this recitation requires downloaded fonts
  bool get requiresDownload => dataSource.type == DataSourceType.downloaded;

  /// Check if this recitation loads from remote URL
  bool get isRemote => dataSource.type == DataSourceType.remote;

  /// Check if this recitation loads from local assets
  bool get isLocal => dataSource.type == DataSourceType.local;
}
