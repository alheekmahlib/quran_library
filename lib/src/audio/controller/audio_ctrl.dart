part of '../audio.dart';

class AudioCtrl extends GetxController {
  // AudioCtrl._();
  static AudioCtrl get instance => Get.isRegistered<AudioCtrl>()
      ? Get.find<AudioCtrl>()
      : Get.put<AudioCtrl>(AudioCtrl(), permanent: true);

  SurahState state = SurahState();

  @override
  Future<void> onInit() async {
    super.onInit();
    loadReaderIndex();
    loadAyahPlaybackSettings();
    await initializeSurahDownloadStatus();
    // تأكد من مزامنة حالة آيات السور مع الملفات الفعلية عند التشغيل/Hot reload
    // await _updateDownloadedAyahsMap();
    // التحقق من عدم وجود مشغل صوت نشط آخر / Check if no other audio service is active
    if (SurahState.isAudioServiceActive) {
      log('Audio service already active, skipping initialization',
          name: 'AudioCtrl');
      return;
    }
    QuranCtrl.instance;
    if (!kIsWeb) {
      state._dir ??= await getApplicationDocumentsDirectory();
    }
    // loadLastSurahAndPosition();
    // فحص آلاف ملفات الآيات عملية ثقيلة لا يجب أن تؤخر تجهيز المشغّل:
    // تُنفّذ في الخلفية لأن نتيجتها للعرض في واجهة التحميل فقط.
    // Scanning thousands of ayah files must not delay player setup; it only
    // feeds the download-manager UI, so it runs in the background.
    unawaited(_updateDownloadedAyahsMap());
    await _addDownloadedSurahToPlaylist();
    getAyahUQNumber(QuranCtrl.instance.state.currentPageNumber.value - 1);

    debounce(
      QuranCtrl.instance.state.currentPageNumber,
      (pageNumber) => getAyahUQNumber(pageNumber - 1),
      time: const Duration(milliseconds: 300),
    );

    state.surahsPlayList = List.generate(114, (i) {
      state.selectedSurahIndex.value = i;
      return AudioSource.uri(
        Uri.parse(urlSurahFilePath),
      );
    });
    state.selectedSurahIndex.value = 0;

    // ابدأ كل جلسة باعتبار الخدمة غير مهيّأة، ولا تستخدم تخزينًا دائمًا
    state.audioServiceInitialized.value = false;
    if (!kIsWeb && (Platform.isIOS || Platform.isAndroid || Platform.isMacOS)) {
      if (!state.audioServiceInitialized.value) {
        if (!QuranCtrl.instance.state.isQuranLoaded) {
          await QuranCtrl.instance.loadQuranDataV3().then((_) async {
            await initAudioService();
            await setCachedArtUri();
            await lastAudioSource();
          });
        } else {
          await initAudioService();
          await setCachedArtUri();
          await lastAudioSource();
        }
      } else {
        await QuranCtrl.instance.loadQuranDataV3();
        log("Audio service already initialized",
            name: 'surah_audio_controller');
        // ضمن حالة التهيئة المسبقة، احرص على مزامنة صورة الغلاف وMediaItem
        await setCachedArtUri();
        await lastAudioSource();
      }
    }
    // Future.delayed(const Duration(milliseconds: 700))
    //     .then((_) => jumpToSurah(state.currentAudioListSurahNum.value - 1));

    // لا ننشئ مستمعًا عامًا دائمًا هنا.
    // سيتم تفعيل/إلغاء مستمع وضع السور عبر دوال مخصصة حسب الحاجة.

    // تسجيل الخدمة كنشطة / Register service as active
    SurahState.setAudioServiceActive(true);
  }

  @override
  void onClose() {
    super.onClose();
    // إيقاف جميع المشغلات والاشتراكات / Stop all players and subscriptions
    state.cancelAllSubscriptions();
    state.audioPlayer.pause();
    state.audioPlayer.dispose();

    // إلغاء تسجيل الخدمة / Unregister service
    SurahState.setAudioServiceActive(false);
    state.audioServiceInitialized.value = false;
  }

  /// -------- [Methods] ----------

  /// معرّف القارئ في سجلات التنزيل: لكل رواية قراؤها، فلا يكفي رقم القارئ.
  String readerKey(int readerIndex) {
    final recitation = QuranCtrl.instance.currentRecitation;
    return recitation.isHafs
        ? '$readerIndex'
        : '${recitation.name}_$readerIndex';
  }

  /// ينتقل إلى قراء الرواية المعروضة ويوقف تلاوة الرواية السابقة.
  void followRecitation() {
    final recitation = QuranCtrl.instance.currentRecitation;
    if (recitation == state.readersRecitation) return;
    if (state.isDownloading.value) cancelDownload();
    loadReaderIndex();
    // أرقام الآيات تتغير مع الرواية، فلا يصلح ما سُجّل لغيرها.
    state.ayahsDownloadStatus.clear();
    state.ayahPlaylistsCache.clear();
    state.currentAyahUniqueNumber.value = 1;
    state.loadedAyahUq = null;
    update([
      'change_ayah_reader',
      'change_surah_reader',
      'ayahDownloadManager',
      'surahDownloadManager_id',
    ]);
    unawaited(_reloadReaderFiles());
  }

  Future<void> _reloadReaderFiles() async {
    try {
      await state.stopAllAudio();
      getAyahUQNumber(QuranCtrl.instance.state.currentPageNumber.value - 1);
      await initializeSurahDownloadStatus();
      await _updateDownloadedAyahsMap();
      if (state.audioServiceInitialized.value) await changeAudioSource();
    } catch (e, s) {
      log('Could not switch readers: $e', name: 'AudioCtrl', stackTrace: s);
    }
  }

  /// تفعيل مستمع وضع السور: عند اكتمال السورة انتقل تلقائيًا للسورة التالية
  void enableSurahAutoNextListener() {
    // ألغِ أي مستمع سابق مشغّل على نفس الاشتراك المركزي
    state._playerStateSubscription?.cancel();
    state._playerStateSubscription =
        state.audioPlayer.playerStateStream.listen((playerState) async {
      // فحص الحالة فقط عند الاكتمال - تقليل الاستدعاءات
      if (playerState.processingState != ProcessingState.completed) return;
      if (!state.isPlayingSurahsMode) return;
      if (state.surahAutoNextInProgress) return;

      state.surahAutoNextInProgress = true;
      final now = DateTime.now().millisecondsSinceEpoch / 1000.0;
      final last = state.lastTime ?? 0.0;
      // زيادة النافذة الزمنية لمنع التفعيل المزدوج - من 0.3 إلى 1 ثانية
      if ((now - last) < 1.0) {
        state.surahAutoNextInProgress = false;
        return;
      }
      state.lastTime = now;
      try {
        await playNextSurah();
      } catch (e, s) {
        log('Auto-next failed: $e', name: 'AudioCtrl', stackTrace: s);
      } finally {
        state.surahAutoNextInProgress = false;
      }
    });
  }

  /// تعطيل مستمع وضع السور
  void disableSurahAutoNextListener() {
    state._playerStateSubscription?.cancel();
    state._playerStateSubscription = null;
  }

  Future<void> initAudioService() async {
    try {
      await AudioService.init(
        builder: () => AudioHandler.instance,
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.alheekmah.quranPackage.audio',
          androidNotificationChannelName: 'Audio playback',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
      state.audioServiceInitialized.value = true;
    } on PlatformException catch (e, s) {
      // منع تعطل تطبيق المستهلك وإظهار إرشاد واضح للمطور
      log(
        'تعذّرت تهيئة AudioService. تأكد أن MainActivity يرث AudioServiceActivity.\n'
        'Kotlin: class MainActivity: AudioServiceActivity()\n'
        'Java: public class MainActivity extends AudioServiceActivity {}\n'
        'الرسالة الأصلية: ${e.message}',
        name: 'AudioCtrl',
        error: e,
        stackTrace: s,
      );
      if (Get.context != null) {
        // تنبيه ودّي للمستخدم النهائي بدون تفاصيل تقنية
        ToastUtils().showToast(
            Get.context!, 'تعذّرت تهيئة خدمة الصوت. ستعمل دون تحكم بالنظام.');
      }
      // علّم الحالة ليتصرّف المشغّل دون تكامل النظام
      state.audioServiceInitialized.value = false;
      SurahState.setAudioServiceActive(false);
    } catch (e, s) {
      log('Unexpected error initializing AudioService: $e',
          name: 'AudioCtrl', stackTrace: s);
      state.audioServiceInitialized.value = false;
      SurahState.setAudioServiceActive(false);
    }
  }

  /// -------- [DownloadingMethods] ----------

  /// يشغّل السورة الحالية من الملف المحلي إن كان صالحًا، وإلا ينزّلها أولًا.
  ///
  /// Plays the current surah, downloading it first when needed. A file left by
  /// an interrupted download is discarded instead of being played, and a failed
  /// download no longer leaves the player stuck in the "playing" state.
  Future<void> downloadSurah({int? surahNum}) async {
    if (_isSurahMissing(
        null, _surahReader, surahNum ?? state.currentAudioListSurahNum.value)) {
      return;
    }
    final isConnected = InternetConnectionController.instance.isConnected;
    // إيقاف أي صوت نشط أولاً / Stop any active audio first
    await state.stopAllAudio();

    // تفعيل حفظ موضع السورة عند بدء التشغيل
    enableSurahPositionSaving();

    if (surahNum != null) {
      state.selectedSurahIndex.value = (surahNum - 1);
    }
    // وضع السور: يفعّل الانتقال التلقائي وحفظ الموضع في واجهة المشغّل.
    state.isPlayingSurahsMode = true;
    state.loadedAyahUq = null;
    enableSurahAutoNextListener();

    // على الويب: لا تنزيلات محلية، شغّل مباشرةً من الرابط
    if (kIsWeb) {
      try {
        await state.audioPlayer.setAudioSource(
          AudioSource.uri(Uri.parse(urlSurahFilePath), tag: mediaItem),
        );
        _startPlayback();
      } catch (e) {
        state.isPlaying.value = false;
        log('Failed to stream surah: $e', name: 'AudioCtrl');
      }
      return;
    }

    final String filePath = localSurahFilePath;
    final File file = File(filePath);
    log("File Path: $filePath", name: 'AudioCtrl');

    if (await _hasContent(filePath)) {
      log("File exists. Playing...", name: 'AudioCtrl');
      if (await _playLocalSurah(filePath)) return;
    } else if (await file.exists()) {
      // ملف مبتور من تنزيل سابق متوقف: احذفه ثم أعد التنزيل.
      // Truncated file from an aborted download: drop it and download again.
      log("Deleting incomplete surah file $filePath", name: 'AudioCtrl');
      try {
        await file.delete();
      } catch (_) {}
    }

    if (!isConnected) {
      if (Get.context != null) {
        ToastUtils().showToast(Get.context!, 'لا يوجد اتصال بالإنترنت');
      }
      return;
    }

    log("File doesn't exist. Downloading...", name: 'AudioCtrl');
    log("Downloading from URL: $urlSurahFilePath", name: 'AudioCtrl');
    if (!await _downloadFile(filePath, urlSurahFilePath)) {
      // لا نترك المشغّل في حالة تشغيل وهمية عند فشل التنزيل.
      state.isPlaying.value = false;
      if (Get.context != null) {
        ToastUtils().showToast(Get.context!,
            'تعذّر تنزيل السورة. تحقّق من الاتصال بالإنترنت وحاول مجددًا');
      }
      return;
    }
    _addFileAudioSourceToPlayList(filePath);
    onDownloadSuccess(state.currentAudioListSurahNum.value);
    log("File successfully downloaded and saved to $filePath",
        name: 'AudioCtrl');
    await _playLocalSurah(filePath);
  }

  /// يشغّل ملف سورة محليًا ويعيد true عند بدء التشغيل.
  /// Plays a local surah file; returns whether playback started.
  Future<bool> _playLocalSurah(String filePath) async {
    try {
      await state.audioPlayer.setAudioSource(
        AudioSource.file(filePath, tag: mediaItem),
      );
      _startPlayback();
      return true;
    } catch (e) {
      state.isPlaying.value = false;
      log('Failed to play local surah $filePath: $e', name: 'AudioCtrl');
      return false;
    }
  }

  /// يبدأ التشغيل دون انتظار نهايته.
  ///
  /// [AudioPlayer.play] لا يكتمل إلا عند الإيقاف المؤقت أو التوقف أو انتهاء
  /// المقطع، فانتظاره كان يُبقي [downloadSurah] و`startDownloadSurah` معلّقين
  /// طوال مدة السورة.
  ///
  /// Starts playback without waiting for it to end. [AudioPlayer.play] only
  /// completes on pause, stop or completion, so awaiting it kept
  /// [downloadSurah] and `startDownloadSurah` pending for the whole surah.
  void _startPlayback() {
    state.isPlaying.value = true;
    state.audioPlayer.play().catchError((Object e) {
      state.isPlaying.value = false;
      log('Playback failed: $e', name: 'AudioCtrl');
    });
  }

  /// هل الملف موجود فعلًا وليس فارغًا؟ (التنزيلات المقطوعة تترك ملفات 0 بايت)
  /// Whether [path] exists and has content; aborted downloads leave 0-byte files.
  Future<bool> _hasContent(String path) async {
    if (kIsWeb) return false;
    return AudioFileFetcher.hasContent(path);
  }

  /// يتأكد من وجود الملف محليًا وينزّله عند الحاجة.
  ///
  /// يعيد مسار الملف عند توفره وصالحيته، أو `null` إذا تعذّر ذلك (لا اتصال،
  /// فشل التنزيل). الملفات الفارغة/المبتورة تُحذف ويُعاد تنزيلها.
  ///
  /// Ensures [fileName] exists locally, downloading it when needed. Returns the
  /// path when a usable file is available, or `null` on failure so callers do
  /// not try to play a missing or truncated file.
  Future<String?> _downloadFileIfNotExist(String url, String fileName,
      {BuildContext? context,
      bool showSnakbars = true,
      bool setDownloadingStatus = true,
      int? ayahUqNumber}) async {
    final isConnected = InternetConnectionController.instance.isConnected;
    final isPhoneData = InternetConnectionController.instance.isPhoneData;
    String path = join((await state.dir).path, fileName);
    var file = File(path);
    bool exists = await _hasContent(path);

    if (!exists) {
      if (await file.exists()) {
        // ملف مبتور من محاولة سابقة: احذفه حتى لا يُعتبر تنزيلًا مكتملًا.
        try {
          await file.delete();
        } catch (e) {
          log('Error deleting incomplete file $path: $e', name: 'AudioCtrl');
        }
      }
      if (setDownloadingStatus && state.isDownloading.isFalse) {
        state.isDownloading.value = true;
      }

      try {
        await Directory(dirname(path)).create(recursive: true);
      } catch (e) {
        log('Error creating directory: $e', name: 'AudioCtrl');
      }

      if (context != null && context.mounted) {
        if (showSnakbars && !state.snackBarShownForBatch) {
          if (!isConnected) {
            ToastUtils().showToast(context, 'لا يوجد اتصال بالإنترنت');
          } else if (isPhoneData) {
            state.snackBarShownForBatch = true; // Set the flag to true
            ToastUtils()
                .showToast(context, 'تنبيه: أنت تستخدم بيانات الجوال للتحميل');
          }
        }
      }

      // Proceed with the download
      if (!isConnected) {
        if (context != null && context.mounted) {
          ToastUtils().showToast(context, 'لا يوجد اتصال بالإنترنت');
        }
        if (setDownloadingStatus) state.isDownloading.value = false;
        return null;
      }
      final downloaded = await _downloadFile(path, url,
          ayahUqNumber: ayahUqNumber,
          updateGlobalDownloading: setDownloadingStatus);
      if (!downloaded || !await _hasContent(path)) {
        if (setDownloadingStatus) state.isDownloading.value = false;
        return null;
      }
    }

    if (setDownloadingStatus && state.isDownloading.isTrue) {
      state.isDownloading.value = false;
    }

    // update(['audio_seekBar_id']);
    return path;
  }

  /// ينزّل [url] إلى [path] مع تحديث مؤشرات التقدم في الواجهة.
  ///
  /// التنزيل نفسه ذري عبر [AudioFileFetcher]: ملف مؤقت يُنقل بعد اكتماله، فلا
  /// يُعتبر ملف مبتور تنزيلًا صالحًا في المحاولة التالية.
  ///
  /// Downloads [url] into [path] while updating the progress state. The
  /// download itself is atomic through [AudioFileFetcher], so an interrupted
  /// download can never masquerade as a valid file.
  Future<bool> _downloadFile(String path, String url,
      {int? ayahUqNumber, bool updateGlobalDownloading = true}) async {
    final Dio dio = AudioFileFetcher.newDio();
    state.cancelToken = CancelToken();

    try {
      // حجم الملف للعرض فقط: فشل HEAD لا يجب أن يمنع التنزيل.
      try {
        final piece = Mp3Piece.parse(url);
        final String? header = piece != null
            ? '${piece.end - piece.start}'
            : (await dio.head(url))
                .headers
                .value(HttpHeaders.contentLengthHeader);
        final int? contentLength = header != null ? int.tryParse(header) : null;
        if (contentLength != null && contentLength > 0) {
          state.fileSize.value = contentLength;
          log('File size: $contentLength bytes');
        } else {
          log('Could not determine file size.');
        }
      } catch (e) {
        log('HEAD request failed for $url: $e', name: 'AudioCtrl');
      }

      if (updateGlobalDownloading) {
        state.isDownloading.value = true;
      }
      state.progressString.value = "0";
      state.progress.value = 0.0;
      state.downloadProgress.value = 0;
      update(['surahDownloadManager_id']);

      final bool ok = await AudioFileFetcher.fetch(
        url,
        path,
        dio: dio,
        cancelToken: state.cancelToken,
        onReceiveProgress: (rec, total) {
          final int size = total > 0 ? total : state.fileSize.value;
          if (size <= 0) return;
          final double ratio = (rec / size).clamp(0.0, 1.0);
          state.progressString.value = (ratio * 100).toStringAsFixed(0);
          state.progress.value = ratio;
          // بالبايت دائمًا: المنزّل المخصّص يبلّغ نسبة لا بايتات.
          // Always in bytes: a custom downloader reports a ratio, not bytes.
          state.downloadProgress.value = state.fileSize.value > 0
              ? (ratio * state.fileSize.value).round()
              : rec;
          update(['surahDownloadManager_id']);
        },
      );

      if (!ok) {
        // أعد المؤشرات إلى الصفر فقط عند الفشل؛ عند النجاح تبقى على 100%.
        state.progressString.value = "0";
        state.progress.value = 0.0;
        state.downloadProgress.value = 0;
        return false;
      }

      state.progressString.value = "100";
      state.progress.value = 1.0;
      log("Download completed for $path", name: 'AudioCtrl');
      if (ayahUqNumber != null) {
        state.ayahsDownloadStatus[ayahUqNumber] = true;
        // تحديث واجهة مدير تنزيل الآيات لعرض التقدم
        update(['ayahDownloadManager']);
      }
      return true;
    } finally {
      if (updateGlobalDownloading) {
        state.isDownloading.value = false;
      }
      update(['surahDownloadManager_id']);
    }
  }

  Future<void> initializeSurahDownloadStatus() async {
    Map<String, bool> initialStatus = await checkAllSurahsDownloaded();
    state.surahDownloadStatus.value = initialStatus;
  }

  void updateDownloadStatus(int surahNumber, bool downloaded) {
    String key = '${readerKey(state.surahReaderIndex.value)}_$surahNumber';
    final newStatus = Map<String, bool>.from(state.surahDownloadStatus.value);
    newStatus[key] = downloaded;
    state.surahDownloadStatus.value = newStatus;
  }

  void onDownloadSuccess(int surahNumber) {
    updateDownloadStatus(surahNumber, true);
  }

  Future<Map<String, bool>> checkAllSurahsDownloaded() async {
    Map<String, bool> surahDownloadStatus = {};
    String currentReader = readerKey(state.surahReaderIndex.value);
    String readerPath = state.surahReaderNamePath;

    if (kIsWeb) {
      // على الويب لا ندير ملفات محلية؛ اعتبر جميع السور غير مُحمّلة محليًا
      for (int i = 1; i <= 114; i++) {
        String key = '${currentReader}_$i';
        surahDownloadStatus[key] = false;
      }
      return surahDownloadStatus;
    }
    final directory = await state.dir;

    for (int i = 1; i <= 114; i++) {
      String filePath =
          '${directory.path}/$readerPath${i.toString().padLeft(3, '0')}.mp3';
      File file = File(filePath);
      String key = '${currentReader}_$i';
      // الملفات الفارغة من تنزيلات متوقفة لا تُعتبر محمّلة.
      surahDownloadStatus[key] = await file.exists() && await file.length() > 0;
    }
    return surahDownloadStatus;
  }

  void cancelDownload() {
    state.isPlaying.value = false;
    // علّم التحميل كمتوقف فورًا لتنعكس الحالة في الواجهة
    state.isDownloading.value = false;
    // إعادة ضبط مؤشرات التقدم حتى لا يبقى شريط "جارِ التحميل" ظاهرًا
    state.progress.value = 0.0;
    state.downloadProgress.value = 0;
    state.progressString.value = '0';
    // إعادة ضبط مؤشر السورة الجاري تحميل آياتها
    state.currentDownloadingAyahSurahNumber.value = -1;
    state.cancelRequested.value = true;
    try {
      if (!(state.cancelToken.isCancelled)) {
        state.cancelToken.cancel('Request cancelled');
      }
    } catch (_) {}
    // جهّز CancelToken جديدًا لعمليات التحميل القادمة
    state.cancelToken = CancelToken();
    update(['surahDownloadManager_id', 'ayahDownloadManager']);
  }

  Future<void> startDownloadOrPlayExistsSurah({int? surahNumber}) async {
    await state.stopAllAudio();
    await downloadSurah(surahNum: surahNumber);
  }

  Future<void> _addDownloadedSurahToPlaylist() async {
    if (kIsWeb) {
      // على الويب: قائمة التحميلات المحلية غير مدعومة
      return;
    }
    final directory = await state.dir;
    for (int i = 1; i <= 114; i++) {
      String filePath =
          '${directory.path}/${state.surahReaderNamePath}${i.toString().padLeft(3, '0')}.mp3';

      File file = File(filePath);

      if (await file.exists()) {
        state.downloadSurahsPlayList.add({
          i: AudioSource.file(
            filePath,
            tag: mediaItem,
          )
        });
      }
    }
  }

  String formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    String twoDigitMinutes = twoDigits(duration.inMinutes.remainder(60));
    String twoDigitSeconds = twoDigits(duration.inSeconds.remainder(60));
    return "${twoDigits(duration.inHours)}:$twoDigitMinutes:$twoDigitSeconds";
  }

  /// تفعيل حفظ آخر موضع استماع للسور فقط
  void enableSurahPositionSaving() {
    // إلغاء أي اشتراك سابق لتفادي التكرار
    state._surahPositionSubscription?.cancel();

    // استخدام DateTime لتتبع آخر وقت حفظ فعلي
    DateTime? lastSaveTime;
    int? lastSavedPosition;

    state._surahPositionSubscription =
        state.audioPlayer.positionStream.listen((position) {
      // حفظ الموضع فقط في وضع السور
      if (state.isPlayingSurahsMode) {
        final positionInSeconds = position.inSeconds;
        state.lastPosition.value = positionInSeconds;
        state.seekNextSeconds.value = positionInSeconds;

        final now = DateTime.now();
        final shouldSave = lastSaveTime == null ||
            now.difference(lastSaveTime!).inSeconds >= 3 ||
            (lastSavedPosition != null &&
                (positionInSeconds - lastSavedPosition!).abs() >= 5);

        // احفظ فقط إذا مر 3 ثوان من آخر حفظ، أو تغير الموضع بشكل كبير (تنقل يدوي)
        if (shouldSave) {
          state.box.write(StorageConstants.lastPosition, positionInSeconds);
          lastSavedPosition = positionInSeconds;
          lastSaveTime = now;

          saveLastSurahListen(state.currentAudioListSurahNum.value);
        }
      }
    });
  }

  /// تعطيل حفظ موضع السورة
  void disableSurahPositionSaving() {
    state._surahPositionSubscription?.cancel();
    state._surahPositionSubscription = null;

    // حفظ الموضع والسورة الأخيرة قبل التعطيل
    if (state.isPlayingSurahsMode && state.lastPosition.value > 0) {
      state.box.write(StorageConstants.lastPosition, state.lastPosition.value);
      saveLastSurahListen(state.currentAudioListSurahNum.value);
    }
  }

  /// يحوّل [SurahState.appIconUrl] إلى [SurahState.cachedArtUri] لإشعار الخلفية.
  ///
  /// الصيغ المقبولة: رابط http(s)، أو رابط file://، أو مسار ملف مطلق موجود،
  /// أو أي مسار أصل (asset) مُعلن في pubspec مثل `assets/logo.png` أو
  /// `images/logo.png` أو `packages/<pkg>/...`. عند الفشل يُستخدم شعار المكتبة.
  ///
  /// Resolves [SurahState.appIconUrl] into [SurahState.cachedArtUri] for the
  /// background notification. Accepts an http(s) URL, a file:// URI, an
  /// existing absolute file path, or any asset path declared in pubspec.
  /// Falls back to the bundled library logo on failure.
  Future<void> setCachedArtUri() async {
    final requestId = ++state.artRequestId;
    final iconRef = state.appIconUrl.value.trim();
    if (iconRef.isEmpty) {
      await _useDefaultArt(requestId);
      return;
    }

    final parsed = Uri.tryParse(iconRef);
    if (parsed != null &&
        (parsed.scheme == 'http' ||
            parsed.scheme == 'https' ||
            parsed.scheme == 'file')) {
      await _applyArtUri(requestId, parsed);
      return;
    }

    if (!kIsWeb) {
      final file = File(iconRef);
      if (isAbsolute(iconRef) && await file.exists()) {
        await _applyArtUri(requestId, Uri.file(file.path));
        return;
      }
    }

    // أي مسار نسبي آخر يُعامل كأصل / Any other relative path is an asset.
    await _setCachedArtUriFromAssetPath(iconRef, requestId: requestId);
  }

  Future<void> setCachedArtUriFromAsset() =>
      _useDefaultArt(++state.artRequestId);

  Future<void> _useDefaultArt(int requestId) => _setCachedArtUriFromAssetPath(
        SurahState.defaultAppIcon,
        requestId: requestId,
        fallbackToDefault: false,
      );

  /// يطبّق [uri] فقط إن كان [requestId] هو أحدث طلب.
  /// Applies [uri] only if [requestId] is still the latest request.
  Future<void> _applyArtUri(int requestId, Uri uri) async {
    if (requestId != state.artRequestId) return;
    state.cachedArtUri = uri;
    await _refreshCurrentMediaItemArt();
  }

  /// اسم ملف مؤقت فريد مشتق من المسار كاملًا، كي لا يتشارك أصلان بالاسم نفسه
  /// (مثل `a/icon.png` و `b/icon.png`) رابطًا واحدًا تخزّن صورته مؤقتًا.
  ///
  /// A unique temp file name derived from the full asset path, so two assets
  /// with the same base name never share one (cached) artwork URI.
  @visibleForTesting
  static String artCacheFileNameFor(String assetPath) =>
      'quran_library_art_${assetPath.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}';

  Future<void> _setCachedArtUriFromAssetPath(
    String assetPath, {
    required int requestId,
    bool fallbackToDefault = true,
  }) async {
    try {
      log('Setting cached art URI from asset: $assetPath', name: 'AudioCtrl');

      if (kIsWeb) {
        await _applyArtUri(requestId, Uri.base.resolve('assets/$assetPath'));
        return;
      }

      final byteData = await rootBundle.load(assetPath);
      if (requestId != state.artRequestId) return;
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/${artCacheFileNameFor(assetPath)}');
      final bytes = byteData.buffer.asUint8List();
      // لا نعيد الكتابة إن كان الملف نفسه موجودًا / Skip rewriting an identical file.
      if (!await file.exists() ||
          !listEquals(await file.readAsBytes(), bytes)) {
        await file.writeAsBytes(bytes, flush: true);
      }
      await _applyArtUri(requestId, Uri.file(file.path));
    } catch (e) {
      log('Could not load notification icon "$assetPath": $e',
          name: 'AudioCtrl');
      if (fallbackToDefault && requestId == state.artRequestId) {
        await _useDefaultArt(requestId);
      }
    }
  }

  /// يستبدل المقطع الجاري بآخر يبدأ من تلقاء نفسه، ويُبقي خدمة الصوت قائمة
  /// أثناء ذلك: انظر [AudioHandler._currentState].
  Future<void> _changeSource(Future<void> Function() change) async {
    final token = Object();
    state._sourceChanges.add(token);
    try {
      await change();
    } finally {
      if (state._sourceChanges.remove(token)) _refreshSystemState();
    }
  }

  /// يتخلى عن بدء مرتقب لأن المستخدم أوقف التلاوة قبله.
  void _cancelPendingStart() {
    if (!state.isAboutToPlay) return;
    state._sourceChanges.clear();
    state._isInterrupted = false;
    state.invalidatePlayRequests();
    _refreshSystemState();
  }

  void _refreshSystemState() {
    if (state.audioServiceInitialized.value) {
      AudioHandler.instance._refreshState();
    }
  }

  Future<void> pausePlayer() async {
    // أي تشغيل ما زال ينتظر تنزيلًا أو تجهيزًا يتخلى عن البدء.
    state.invalidatePlayRequests();
    _cancelPendingStart();
    state.isPlaying.value = false;
    await state.audioPlayer.pause();
    // إيقاف جميع الاشتراكات عند الإيقاف / Cancel all subscriptions when pausing
    state.cancelAllSubscriptions();
    // تعطيل حفظ موضع السورة عند الإيقاف
    disableSurahPositionSaving();
  }

  /// التحقق من الصلاحيات الصوتية / Check audio permissions
  Future<bool> requestAudioFocus() async {
    try {
      // التأكد من عدم وجود مشغل صوت آخر نشط
      // Make sure no other audio player is active
      if (SurahState.isAudioServiceActive &&
          !identical(this, AudioCtrl.instance)) {
        log('Another audio service is already active', name: 'AudioCtrl');
        return false;
      }
      return true;
    } catch (e) {
      log('Error requesting audio focus: $e', name: 'AudioCtrl');
      return false;
    }
  }

  /// التحقق من إمكانية التشغيل / Check if playback is allowed
  Future<bool> canPlayAudio() async {
    final hasAudioFocus = await requestAudioFocus();
    if (!hasAudioFocus) {
      if (Get.context != null) {
        ToastUtils().showToast(
            Get.context!, 'يتم تشغيل صوت آخر في التطبيق. يرجى إيقافه أولاً.');
      }
      return false;
    }
    return true;
  }

  /// تحديث رابط أيقونة التطبيق / Update app icon URL
  /// [iconUrl] - الرابط الجديد لأيقونة التطبيق / New URL for app icon
  /// تُستدعى من build() في الشاشات، لذا تتخطى العمل إن لم تتغير الأيقونة.
  /// Called from screens' build(), so it is a no-op when nothing changed.
  Future<void> updateAppIconUrl(String iconUrl) async {
    final trimmed = iconUrl.trim();
    if (trimmed == state.appIconUrl.value.trim() &&
        state.cachedArtUri != null) {
      return;
    }
    log('Updating app icon URL to: $trimmed', name: 'AudioCtrl');

    // تحديث الرابط / Update the URL
    state.appIconUrl.value = trimmed;

    // تحديث الأيقونة المخزنة مؤقتاً / Update cached icon
    await setCachedArtUri();
  }

  /// الحصول على رابط أيقونة التطبيق الحالي / Get current app icon URL
  String get currentAppIconUrl => state.appIconUrl.value;

  /// إعادة تعيين أيقونة التطبيق للشعار الافتراضي / Reset app icon to the default logo
  Future<void> resetAppIconToDefault() async {
    state.appIconUrl.value = SurahState.defaultAppIcon;
    await setCachedArtUriFromAsset();
  }

  void didChangeAppLifecycleState(AppLifecycleState states) {
    if (states == AppLifecycleState.paused) {
      state.audioPlayer.stop();
      state.isPlaying.value = false;
    }
  }

  /// إعادة بث MediaItem الحالي ليعكس artUri المحدث
  Future<void> _refreshCurrentMediaItemArt() async {
    if (!state.audioServiceInitialized.value) return;
    try {
      // العنصر المعروض نفسه (سورة أو آية) بالصورة الجديدة.
      final handler = AudioHandler.instance;
      handler.mediaItem.add((handler.mediaItem.value ?? mediaItem)
          .copyWith(artUri: state.cachedArtUri));
    } catch (e, s) {
      log('Failed to refresh MediaItem art: $e',
          name: 'AudioCtrl', stackTrace: s);
    }
  }

  void getAyahUQNumber(int pageNumber) {
    final ayahs =
        QuranCtrl.instance.getCurrentPageAyahsSeparatedForBasmalah(pageNumber);
    // الانتقال إلى صفحة الآية الحالية لا يعيدها إلى أول الصفحة.
    final current = state.currentAyahUniqueNumber.value;
    if (ayahs.any((g) => g.any((a) => a.ayahUQNumber == current))) return;
    if (ayahs.isNotEmpty) {
      final newValue = ayahs.first.first.ayahUQNumber;
      if (state.currentAyahUniqueNumber.value != newValue) {
        state.currentAyahUniqueNumber.value = newValue;
      }
    }
  }
}
