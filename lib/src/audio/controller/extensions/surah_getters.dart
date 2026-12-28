part of '../../audio.dart';

extension SurahGetters on AudioCtrl {
  /// -------- [Getters] ----------

  String get localSurahFilePath {
    if (kIsWeb) {
      return '';
    }
    return join(
      state._dir!.path,
      '${state.surahReaderNamePath}${state.currentAudioListSurahNum.value.toString().padLeft(3, "0")}.mp3',
    );
  }

  ReaderInfo get _surahReader =>
      ReadersConstants.activeSurahReaders[state.surahReaderIndex.value];

  ReaderInfo get _ayahReader =>
      ReadersConstants.activeAyahReaders[state.ayahReaderIndex.value];

  /// يُعلم المستخدم إن لم يكن للقارئ تسجيل لهذه السورة، ويعيد true عندها.
  bool _isSurahMissing(BuildContext? context, ReaderInfo reader, int surah) {
    if (reader.hasSurah(surah)) return false;
    _showAyahToast(
        context,
        '${QuranCtrl.instance.surahs[surah - 1].arabicName}: '
        'لا يوجد تسجيل لها بصوت ${reader.name.tr} في هذه الرواية');
    return true;
  }

  String get urlSurahFilePath {
    return '${state.surahReaderUrl}${state.surahReaderNamePath}${state.currentAudioListSurahNum.value.toString().padLeft(3, "0")}.mp3';
  }

  /// single verse
  /// الحصول على الآية الحالية - Get current ayah
  AyahModel get currentAyah {
    try {
      return QuranCtrl.instance.ayahs.firstWhere(
          (a) => a.ayahUQNumber == state.currentAyahUniqueNumber.value);
    } catch (e) {
      // في حالة عدم العثور على الآية، إرجاع الآية الأولى
      // If ayah not found, return first ayah
      return QuranCtrl.instance.ayahs.first;
    }
  }

  /// الحصول على السورة الحالية للآية - Get current surah for the ayah
  SurahModel get currentAyahsSurah {
    try {
      return QuranCtrl.instance.surahs
          .firstWhere((s) => s.surahNumber == currentAyah.surahNumber!);
    } catch (e) {
      // في حالة عدم العثور على السورة، إرجاع السورة الأولى
      // If surah not found, return first surah
      return QuranCtrl.instance.surahs.first;
    }
  }

  /// single verse
  int get currentSurahNumber => currentAyahsSurah.surahNumber;

  Stream<PackagePositionData> get audioStream => positionDataStream;

  MediaItem get mediaItem => MediaItem(
        id: '${state.currentAudioListSurahNum.value}',
        title: QuranCtrl.instance
            .surahs[(state.currentAudioListSurahNum.value - 1)].arabicName,
        artist: ReadersConstants
            .activeSurahReaders[state.surahReaderIndex.value].name.tr,
        artUri: state.cachedArtUri,
      );

  Future<void> lastAudioSource() async {
    loadLastSurahAndPosition();
    await updateMediaItemAndPlay();
  }

  Future<void> updateMediaItemAndPlay() async {
    state.loadedAyahUq = null;
    final newMediaItem = mediaItem;
    AudioHandler.instance.mediaItem.add(newMediaItem);

    final isDownloaded = state
        .isSurahDownloadedByNumber(state.currentAudioListSurahNum.value)
        .value;
    if (!_surahReader.hasSurah(state.currentAudioListSurahNum.value)) {
      await state.audioPlayer.clearAudioSources();
      return;
    }
    // إذا لم تكن السورة محمّلة وتبين عدم وجود اتصال، لا نحاول تحميل الشبكة
    if (!isDownloaded && !InternetConnectionController.instance.isConnected) {
      log('Skipped setting audio source: offline and file not downloaded',
          name: 'AudioCtrl');
      return;
    }
    try {
      final audioSource = isDownloaded
          ? AudioSource.file(
              localSurahFilePath,
              tag: newMediaItem,
            )
          : AudioSource.uri(
              Uri.parse(urlSurahFilePath),
              tag: newMediaItem,
            );
      await state.audioPlayer.setAudioSource(audioSource);
      await state.audioPlayer.seek(
        Duration(seconds: state.lastPosition.value.toInt()),
      );
    } on PlatformException catch (e, s) {
      log('PlatformException while setting audio source: ${e.message}',
          name: 'AudioCtrl', stackTrace: s, error: e);
      if (Get.context != null) {
        ToastUtils().showToast(
            Get.context!, 'تعذّر تحميل السورة. تحقّق من الاتصال وحاول مجددًا');
      }
    } catch (e, s) {
      log('Unexpected error setting audio source: $e',
          name: 'AudioCtrl', stackTrace: s);
    }
  }

  Stream<PackagePositionData> get positionDataStream =>
      r.Rx.combineLatest3<Duration, Duration, Duration?, PackagePositionData>(
          state.audioPlayer.positionStream,
          state.audioPlayer.bufferedPositionStream,
          state.audioPlayer.durationStream,
          (position, bufferedPosition, duration) => PackagePositionData(
              position, bufferedPosition, duration ?? Duration.zero));

  Stream<PackagePositionData> get downloadPositionDataStream =>
      r.Rx.combineLatest3<Duration, Duration, Duration?, PackagePositionData>(
          state.audioPlayer.positionStream,
          state.audioPlayer.bufferedPositionStream,
          state.audioPlayer.durationStream,
          (position, bufferedPosition, duration) => PackagePositionData(
              position, bufferedPosition, duration ?? Duration.zero));
  String get ayahReaderValue => ReadersConstants
      .activeAyahReaders[state.ayahReaderIndex.value].readerNamePath;

  /// أسماء ملفات آيات السورة الحالية للقارئ الحالي.
  ///
  /// File names of the current surah's ayahs for the active reader. The surah,
  /// the reader and the URL style are resolved once instead of once per ayah:
  /// the previous version resolved the surah (a lookup over all 6236 ayahs) and
  /// the reader for every single ayah, which made building the playlist take
  /// seconds for a long surah such as Al-Baqarah.
  List<String> get selectedSurahAyahsFileNames {
    final SurahModel surah = currentAyahsSurah;
    final bool isFirstSource =
        ReadersConstants.activeAyahReaders[state.ayahReaderIndex.value].url ==
            ReadersConstants.ayahs1stSource;
    final String readerPath = ayahReaderValue;
    final String surahPrefix = surah.surahNumber.toString().padLeft(3, '0');

    return List<String>.generate(surah.ayahs.length, (i) {
      final AyahModel ayah = surah.ayahs[i];
      final String fileName = isFirstSource
          ? '${ayah.ayahUQNumber}.mp3'
          : '$surahPrefix${ayah.ayahNumber.toString().padLeft(3, '0')}.mp3';
      return join(readerPath, fileName);
    });
  }

  /// روابط آيات السورة الحالية. تبني الأسماء مرة واحدة فقط؛ النسخة السابقة
  /// كانت تعيد بناء القائمة كاملة لكل آية (O(n²)) فتستغرق ثوانٍ لسورة طويلة.
  ///
  /// URLs of the current surah's ayahs. The names are built once; the previous
  /// version rebuilt the whole list for every ayah (O(n²)).
  List<String> get selectedSurahAyahsUrls {
    final ReaderInfo reader =
        ReadersConstants.activeAyahReaders[state.ayahReaderIndex.value];
    final List<String> fileNames = selectedSurahAyahsFileNames;
    return List<String>.generate(
        fileNames.length, (i) => reader.ayahUrl(fileNames[i]));
  }

  String get ayahDownloadSource =>
      ReadersConstants.activeAyahReaders[state.ayahReaderIndex.value].url;

  String get currentAyahUrl =>
      ReadersConstants.activeAyahReaders[state.ayahReaderIndex.value]
          .ayahUrl(currentAyahFileName);

  String get currentAyahFileName {
    final fileName = ReadersConstants
                .activeAyahReaders[state.ayahReaderIndex.value].url ==
            ReadersConstants.ayahs1stSource
        ? '${state.currentAyahUniqueNumber.value}.mp3'
        : '${currentAyahsSurah.surahNumber.toString().padLeft(3, '0')}${currentAyah.ayahNumber.toString().padLeft(3, '0')}.mp3';

    return join(ayahReaderValue, fileName);
  }

  /// كل آيات السورة كمصادر صوت: ملف محلي عند توفره وإلا رابط الشبكة.
  ///
  /// Every ayah of the current surah as an audio source: the local file when it
  /// is downloaded, the network URL otherwise. The file names, URLs and media
  /// items are built once instead of once per ayah.
  List<AudioSource> get currentSurahAudioSources {
    final SurahModel surah = currentAyahsSurah;
    final List<String> fileNames = selectedSurahAyahsFileNames;
    final List<String> urls = selectedSurahAyahsUrls;
    final List<MediaItem> mediaItems = mediaItemsForCurrentSurah;
    final String? directoryPath = kIsWeb ? null : state._dir!.path;

    return List<AudioSource>.generate(fileNames.length, (i) {
      final MediaItem tag = mediaItems[i];
      if (kIsWeb) {
        // على الويب: استخدم روابط الشبكة دائمًا
        return AudioSource.uri(Uri.parse(urls[i]), tag: tag);
      }

      /// check if file is downloaded or add it as uri
      final int ayahUq = surah.ayahs[i].ayahUQNumber;
      final bool isDownloaded = state.ayahsDownloadStatus[ayahUq] == true;
      if (!isDownloaded) {
        // عند عدم التحميل استخدم رابط الشبكة الصحيح بدل المسار المحلي غير الموجود
        return AudioSource.uri(Uri.parse(urls[i]), tag: tag);
      }
      return AudioSource.file(
        join(directoryPath!, fileNames[i]),
        tag: tag,
      );
    });
  }

  /// عنوان الآية في إشعار النظام. في نص غير حفص رموز ضبط لا ترسمها خطوط
  /// أنظمة كثيرة، فيُعرض موضع الآية بدل نصها.
  String _ayahTitle(AyahModel ayah) => QuranCtrl.instance.isHafs
      ? ayah.text
      : '${ayah.arabicName} - ${ayah.ayahNumber}';

  MediaItem get mediaItemForCurrentAyah => MediaItem(
        id: '${state.currentAyahUniqueNumber.value}',
        title: _ayahTitle(QuranCtrl.instance
            .getSurahDataByAyahUQ(state.currentAyahUniqueNumber.value)
            .ayahs
            .firstWhere(
                (a) => a.ayahUQNumber == state.currentAyahUniqueNumber.value)),
        artist: ReadersConstants
            .activeAyahReaders[state.ayahReaderIndex.value].name.tr,
        artUri: state.cachedArtUri,
      );

  /// عناصر الوسائط لآيات السورة الحالية. السورة واسم القارئ يُحسبان مرة واحدة؛
  /// كان كل عنصر يبحث عن السورة مرتين في 6236 آية.
  ///
  /// Media items for the current surah's ayahs. The surah and reader name are
  /// resolved once; each item used to look the surah up twice.
  List<MediaItem> get mediaItemsForCurrentSurah {
    final SurahModel surah = currentAyahsSurah;
    final String artist =
        ReadersConstants.activeAyahReaders[state.ayahReaderIndex.value].name.tr;
    final Uri? artUri = state.cachedArtUri;
    return List<MediaItem>.generate(surah.ayahs.length, (i) {
      final AyahModel ayah = surah.ayahs[i];
      return MediaItem(
        id: '${ayah.ayahUQNumber}',
        title: _ayahTitle(ayah),
        artist: artist,
        artUri: artUri,
      );
    });
  }

  bool get isLastAyahInPage =>
      QuranCtrl.instance
          .getSurahDataByAyahUQ(state.currentAyahUniqueNumber.value)
          .ayahs
          .last
          .ayahUQNumber ==
      state.currentAyahUniqueNumber.value;

  bool get isFirstAyahInPage =>
      QuranCtrl.instance
          .getSurahDataByAyahUQ(state.currentAyahUniqueNumber.value)
          .ayahs
          .first
          .ayahUQNumber ==
      state.currentAyahUniqueNumber.value;

  bool get isLastAyahInSurah =>
      QuranCtrl.instance
          .getSurahDataByAyahUQ(state.currentAyahUniqueNumber.value)
          .ayahs
          .last
          .ayahUQNumber ==
      state.currentAyahUniqueNumber.value;

  bool get isFirstAyahInSurah =>
      QuranCtrl.instance
          .getSurahDataByAyahUQ(state.currentAyahUniqueNumber.value)
          .ayahs
          .first
          .ayahUQNumber ==
      state.currentAyahUniqueNumber.value;

  bool get isLastAyahInSurahButNotInPage =>
      isLastAyahInSurah && !isLastAyahInPage;

  bool get isLastAyahInSurahAndPage => isLastAyahInSurah && isLastAyahInPage;

  bool get isLastAyahInPageButNotInSurah =>
      isLastAyahInPage && !isLastAyahInSurah;

  bool get isFirstAyahInPageButNotInSurah =>
      isFirstAyahInPage && !isFirstAyahInSurah;

  String get textDurationFormatted =>
      formatDuration(Duration(seconds: state.lastPosition.value));

  /// الحصول على نص "آية" أو "آيات" بناءً على العدد
  /// Get "ayah" or "ayat" text based on count
  /// [ayahCount] - عدد الآيات / Number of ayahs
  /// [style] - الستايل المخصص (اختياري) / Custom style (optional)
  String getAyahOrAyat(int ayahCount, {SurahAudioStyle? style}) {
    final singularText = style?.ayahSingularText ?? 'آية';
    final pluralText = style?.ayahPluralText ?? 'آيات';
    return ayahCount > 10 ? singularText : pluralText;
  }
}
