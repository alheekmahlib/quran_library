part of '../audio.dart';

class SurahState {
  /// -------- [Variables] ----------

  AudioPlayer audioPlayer = AudioPlayer();
  bool isPlayingSurahsMode = false;

  // إدارة حالة الصوت المركزية / Central audio state management
  static bool _isAudioServiceActive = false;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  // قد تتغير أنواع الدفق (int? أو SequenceState) بحسب واجهة المشغّل، لذا نجعلها غير مقيّدة
  StreamSubscription? _currentIndexSubscription;
  // StreamSubscription مخصص لحفظ آخر استماع للسور فقط
  StreamSubscription<Duration>? _surahPositionSubscription;

  // getter وsetter للحالة النشطة / getter and setter for active state
  static bool get isAudioServiceActive => _isAudioServiceActive;
  static void setAudioServiceActive(bool value) =>
      _isAudioServiceActive = value;
  RxBool isDownloading = false.obs;
  RxBool isPlaying = false.obs;
  RxString progressString = "0".obs;
  RxDouble progress = 0.0.obs;
  var cancelToken = CancelToken();
  Uri? cachedArtUri;
  TextEditingController textController = TextEditingController();
  RxInt selectedSurahIndex = 0.obs;
  final ScrollController surahListController = ScrollController();
  String get surahReaderUrl =>
      ReadersConstants.activeSurahReaders[surahReaderIndex.value].url;
  String get surahReaderNamePath => ReadersConstants
      .activeSurahReaders[surahReaderIndex.value].readerNamePath;
  // RxString ayahReaderNameValue = "abdul_basit_murattal/".obs;
  final bool isDisposed = false;
  List<AudioSource>? surahsPlayList;
  List<Map<int, AudioSource>> downloadSurahsPlayList = [];
  double? lastTime;
  RxInt lastPosition = 0.obs;
  Rx<PackagePositionData>? positionData;
  var activeButton = RxString('');
  final TextEditingController textEditingController = TextEditingController();
  RxInt surahReaderIndex = 0.obs;

  /// الرواية التي يعود إليها رقما القارئين المختارين.
  QuranRecitation readersRecitation = QuranRecitation.hafsMushafTajweed;
  // هيكل البيانات: {"readerIndex_surahNumber": bool}
  // مثال: {"0_1": true} يعني القارئ رقم 0، السورة رقم 1 محملة
  final Rx<Map<String, bool>> surahDownloadStatus = Rx<Map<String, bool>>({});

  /// التحقق من تحميل سورة معينة للقارئ الحالي
  RxBool isSurahDownloadedByNumber(int surahNumber) {
    String key =
        '${AudioCtrl.instance.readerKey(surahReaderIndex.value)}_$surahNumber';
    return (surahDownloadStatus.value[key] ?? false).obs;
  }

  Map<int, bool> ayahsDownloadStatus =
      Map.fromEntries(List.generate(6236, (i) => MapEntry(i + 1, false)));
  // كاش لقوائم AudioSource الخاصة بآيات كل سورة لكل قارئ
  final Map<String, List<AudioSource>> ayahPlaylistsCache = {};
  RxInt seekNextSeconds = 5.obs;
  final box = GetStorage();
  RxInt fileSize = 0.obs;
  RxInt downloadProgress = 0.obs;
  RxBool audioServiceInitialized = false.obs;
  RxBool isDirectPlaying = false.obs;
  // منع إعادة الإدخال عند الانتقال التلقائي للسورة التالية
  bool surahAutoNextInProgress = false;
  // إشارة لإلغاء التحميل الجاري (دفعة آيات السورة)
  RxBool cancelRequested = false.obs;
  // رقم السورة الجاري تحميل آياتها حاليًا (-1 إذا لا يوجد)
  RxInt currentDownloadingAyahSurahNumber = (-1).obs;
  Directory? _dir;
  Future<Directory> get dir async {
    if (!kIsWeb) {
      return _dir ??= await getApplicationDocumentsDirectory();
    }
    throw UnsupportedError('Directory access is not supported on web');
  }

  bool snackBarShownForBatch = false;

  /// ===== single verse =====

  RxInt currentAyahUniqueNumber = 1.obs;

  /// الآية المحمّلة في المشغّل، أو null إن كان المحمّل سورة. لا تتأثر بتصفح
  /// المصحف بخلاف [currentAyahUniqueNumber]، وبها يعرف زرا شاشة القفل الوضع.
  ///
  /// The ayah loaded in the player, null when a surah is loaded.
  int? loadedAyahUq;

  int tmpDownloadedAyahsCount = 0;
  RxInt ayahReaderIndex = 0.obs;

  /// if true, then play single ayah only.
  /// false state is not ready.
  bool playSingleAyahOnly = false;

  /// أيقونة الإشعار الافتراضية: شعار المكتبة المضمّن (يعمل دون إنترنت).
  /// Default notification icon: the bundled library logo (works offline).
  static const String defaultAppIcon =
      'packages/quran_library/assets/images/quran_library_logo.png';

  // App icon - يمكن للمستخدم تخصيصه / User can customize the app icon
  // (http(s) URL, asset path, or absolute file path).
  RxString appIconUrl = defaultAppIcon.obs;

  /// رقم آخر طلب لتحويل الأيقونة؛ يمنع نتيجة طلب أقدم من استبدال الأحدث.
  /// Id of the latest icon resolution; stops an older one from overwriting it.
  int artRequestId = 0;
  RxBool isSheetOpen = false.obs;
  RxInt get currentAudioListSurahNum => (selectedSurahIndex.value + 1).obs;

  /// طريقة تشغيل آيات السورة الحالية. / Current ayah playback mode.
  final Rx<AyahPlaybackMode> ayahPlaybackMode =
      AyahPlaybackMode.downloadFirst.obs;

  /// حفظ الآيات في الخلفية على بيانات الجوال (وضع streamAndSave).
  /// Background saving on mobile data (streamAndSave mode).
  final RxBool saveAyahsOnMobileData = false.obs;

  /// هل يظهر اختيار طريقة التشغيل للمستخدم في مدير التحميل؟
  /// Whether users can pick the playback mode in the download manager.
  final RxBool allowUserToChangeAyahPlayback = true.obs;

  /// القيم الافتراضية التي يضبطها المطوّر عبر configureAyahPlayback.
  /// Developer defaults set through configureAyahPlayback.
  AyahPlaybackMode defaultAyahPlaybackMode = AyahPlaybackMode.downloadFirst;
  bool defaultSaveAyahsOnMobileData = false;

  /// حفظ آيات السورة الجاري تشغيلها في الخلفية (null إن لم يكن هناك تشغيل).
  /// Background saving of the ayahs being played (null when idle).
  AyahPrefetcher? ayahPrefetcher;

  /// يوقف حفظ الآيات في الخلفية. / Stops the background ayah saving.
  void cancelAyahPrefetch() {
    ayahPrefetcher?.cancel();
    ayahPrefetcher = null;
  }

  /// رقم آخر طلب تشغيل. يزداد عند الإيقاف كي يتخلى أي تشغيل ينتظر تنزيلًا
  /// أو تجهيزًا عن البدء بعد أن أوقفه المستخدم.
  ///
  /// Id of the latest play request. It grows on pause/stop so a playback that
  /// is still waiting on a download or setup gives up instead of starting
  /// after the user stopped it.
  int playRequestId = 0;

  void invalidatePlayRequests() => playRequestId++;

  /// عمليات استبدال المقطع الجارية، انظر [AudioCtrl._changeSource].
  final Set<Object> _sourceChanges = {};

  /// قاطع التلاوةَ أمر عابر كمكالمة، وستعود من تلقاء نفسها بعده.
  bool _isInterrupted = false;

  /// المشغّل متوقف الآن وسيبدأ من تلقاء نفسه: يُستبدل المقطع أو تجري مكالمة.
  /// The player is stopped but will start by itself: its source is being
  /// swapped, or a phone call has interrupted it.
  bool get isAboutToPlay => _isInterrupted || _sourceChanges.isNotEmpty;

  /// إيقاف جميع الاشتراكات / Cancel all subscriptions
  void cancelAllSubscriptions() {
    cancelAyahPrefetch();
    _playerStateSubscription?.cancel();
    _currentIndexSubscription?.cancel();
    _surahPositionSubscription?.cancel();
    _playerStateSubscription = null;
    _currentIndexSubscription = null;
    _surahPositionSubscription = null;
  }

  /// إيقاف جميع الأصوات / Stop all audio
  Future<void> stopAllAudio() async {
    invalidatePlayRequests();
    _isInterrupted = false;
    await audioPlayer.stop();
    isPlaying.value = false;
    cancelAllSubscriptions();
  }

  RxDouble ayahDownloadProgress = 0.0.obs;
  RxBool isAudioPreparing = false.obs;
  // final QuranRepository _quranRepository = QuranRepository();
}
