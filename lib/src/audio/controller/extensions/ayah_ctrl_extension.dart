// ignore_for_file: use_build_context_synchronously

part of '../../audio.dart';

/// عدد الآيات التي تُحفظ مسبقًا أمام موضع التشغيل.
/// How many ayahs are saved ahead of the playback position.
const int _prefetchLookahead = 5;

/// لاحقة الملف المؤقت لحفظ الآيات في الخلفية، مختلفة عن `.part` الخاصة
/// بمدير التحميل حتى لا يكتب الاثنان في الملف المؤقت نفسه.
/// Temp-file suffix for background saving; differs from the download
/// manager's `.part` so both never write the same temporary file.
const String _prefetchTempSuffix = '.cache.part';

extension AyahCtrlExtension on AudioCtrl {
  /// التمرير التلقائي فعّال؟ لا يوجد PageView أفقي متصل بـ
  /// quranPagesController في هذا الوضع (العرض ListView عمودي)،
  /// فأي استدعاء animateToPage عليه يرمي خطأ.
  bool get _isAutoScrollActive =>
      Get.isRegistered<AutoScrollCtrl>() &&
      AutoScrollCtrl.instance.state.isActive.value;

  /// مصدر آية غير محفوظة. المقطع من ملف سورة يُنزَّل قبل تشغيله: لا يقفز كل
  /// مشغّل بدقة داخل ملف طويل، فتُسمع آية من غير موضعها.
  Future<AudioSource> _remoteAyahSource(
      String url, String fileName, MediaItem tag) async {
    final Mp3Piece? piece = Mp3Piece.parse(url);
    if (piece == null) return AudioSource.uri(Uri.parse(url), tag: tag);
    if (kIsWeb) {
      final Uint8List bytes = await piece.fetch(AudioFileFetcher.newDio());
      return AudioSource.uri(Uri.dataFromBytes(bytes, mimeType: 'audio/mpeg'),
          tag: tag);
    }
    final String path = join(
        (await getTemporaryDirectory()).path, 'quran_library_ayahs', fileName);
    if (!await _hasContent(path) &&
        !await AudioFileFetcher.fetch(url, path,
            tempSuffix: '.${state.playRequestId}.part')) {
      throw Exception('تعذّر تنزيل الآية');
    }
    return AudioSource.file(path, tag: tag);
  }

  /// single Ayah
  ///
  Future<void> _playSingleAyahFile(
      BuildContext? context, int currentAyahUniqueNumber,
      {AyahAudioStyle? ayahAudioStyle}) async {
    log('Playing single ayah: $currentAyahUniqueNumber',
        name: 'AudioController');
    state.tmpDownloadedAyahsCount = 0;

    try {
      // إيقاف أي تشغيل سابق / Stop any previous playback
      await state.stopAllAudio();
      // يتغيّر هذا الرقم إذا أوقف المستخدم التشغيل أثناء التنزيل.
      // Changes if the user stops playback while the ayah downloads.
      final int requestId = state.playRequestId;

      QuranCtrl.instance
          .toggleAyahSelection(state.currentAyahUniqueNumber.value);
      if (kIsWeb) {
        state.loadedAyahUq = state.currentAyahUniqueNumber.value;
        await state.audioPlayer.setAudioSource(
          await _remoteAyahSource(
              currentAyahUrl, currentAyahFileName, mediaItemForCurrentAyah),
        );
      } else {
        // في "تشغيل فقط" (أو عند منع الحفظ عبر بيانات الجوال) لا تنزيل:
        // الملف المحلي إن وُجد وإلا البث.
        final String localPath =
            join((await state.dir).path, currentAyahFileName);
        final String? saved = _shouldSaveWhilePlaying
            ? await _downloadFileIfNotExist(currentAyahUrl, currentAyahFileName,
                context: context, ayahUqNumber: currentAyahUniqueNumber)
            : (await _hasContent(localPath) ? localPath : null);
        if (requestId != state.playRequestId) {
          // أوقف المستخدم التشغيل (أو بدأ تشغيلًا آخر) أثناء التنزيل.
          log('Single ayah playback abandoned: stopped during download',
              name: 'AudioController');
          return;
        }
        // لا تشغّل ملفًا غير موجود: استخدم البث المباشر كبديل.
        final bool hasLocalFile = saved != null && await _hasContent(saved);
        if (!hasLocalFile &&
            !InternetConnectionController.instance.isConnected) {
          _showAyahToast(
              context,
              ayahAudioStyle?.noInternetConnectionText ??
                  'لا يوجد اتصال بالإنترنت');
          return;
        }
        state.loadedAyahUq = state.currentAyahUniqueNumber.value;
        await state.audioPlayer.setAudioSource(
          hasLocalFile
              ? AudioSource.file(
                  saved,
                  tag: mediaItemForCurrentAyah,
                )
              : await _remoteAyahSource(
                  currentAyahUrl, currentAyahFileName, mediaItemForCurrentAyah),
        );
      }
      if (requestId != state.playRequestId) return;
      state.isAudioPreparing.value = false;
      state.isPlaying.value = true;
      await state.audioPlayer.play();
      // log('تحميل $currentAyahFileName تم بنجاح.');
      state._playerStateSubscription ??=
          state.audioPlayer.playerStateStream.listen((d) async {
        if (d.processingState == ProcessingState.completed) {
          state.isPlaying.value = false;
          await state.audioPlayer.stop();
        }
      });
      return;
    } catch (e) {
      state.isPlaying.value = false;
      await state.audioPlayer.stop();
      log('Error in playFile: $e', name: 'AudioController');
    } finally {
      // لا تترك حالة "جارِ التحضير" عالقة في أي مسار خروج.
      state.isAudioPreparing.value = false;
    }
  }

  /// play Ayahs
  ///
  /// يشغّل آيات السورة تتابعًا: كل آية من ملفها المحلي إن كان صالحًا، وإلا من
  /// الشبكة، لذلك لا يتوقف التشغيل على اكتمال تنزيل السورة كلها.
  ///
  /// Plays the surah's ayahs in sequence, each from its local file when usable
  /// and from the network otherwise, so playback starts immediately and no
  /// longer waits for a whole-surah download.
  ///
  /// [resume]: تلاوة بدأها المستخدم من قبل، فلا يُعرض مدير التحميل ثانية.
  Future<void> _playAyahsFile(
      BuildContext? context, int currentAyahUniqueNumber,
      {AyahAudioStyle? ayahAudioStyle,
      AyahDownloadManagerStyle? ayahDownloadManagerStyle,
      bool? isDarkMode,
      bool resume = false}) async {
    final sw = Stopwatch()..start();
    log('TIMER: _playAyahsFile start for surah $currentSurahNumber',
        name: 'AudioTimer');
    // فعّل حالة التحضير لعرض مؤشر الانتظار أثناء تجهيز قائمة الآيات
    state.isAudioPreparing.value = true;
    state.tmpDownloadedAyahsCount = 0;
    final ayahsFilesNames = selectedSurahAyahsFileNames;

    // يتغيّر هذا الرقم إذا أوقف المستخدم التشغيل أثناء التجهيز.
    // Changes if the user stops playback while the playlist is prepared.
    final int requestId = state.playRequestId;

    try {
      final SurahModel surah = currentAyahsSurah;
      final int totalAyahs = ayahsFilesNames.length;

      // احسب فهرس البداية اعتمادًا على ترتيب آيات السورة الحالية لضمان الدقة
      final computedInitialIndex = surah.ayahs
          .indexWhere((a) => a.ayahUQNumber == currentAyahUniqueNumber);
      final int initialIndex =
          computedInitialIndex >= 0 ? computedInitialIndex : 0;

      // الآيات المتوفرة محليًا الآن
      final Set<int> localIndexes =
          kIsWeb ? <int>{} : await _localAyahFiles(currentSurahNumber);
      final bool isConnected =
          kIsWeb || InternetConnectionController.instance.isConnected;
      // "تشغيل الآن دون تحميل" في وضع "تحميل أولًا".
      bool streamWithoutSaving = false;

      // آخر حدّ (غير شامل) يمكن تشغيله: السورة كلها مع الاتصال، وإلا الآيات
      // المحمّلة المتتالية بدءًا من الآية الحالية.
      int playableEnd = totalAyahs;
      if (!isConnected) {
        if (!localIndexes.contains(initialIndex)) {
          _showAyahToast(
              context,
              ayahAudioStyle?.noInternetConnectionText ??
                  'لا يوجد اتصال بالإنترنت');
          return;
        }
        playableEnd = initialIndex;
        while (playableEnd < totalAyahs && localIndexes.contains(playableEnd)) {
          playableEnd++;
        }
        if (playableEnd < totalAyahs) {
          _showAyahToast(
              context, 'لا يوجد اتصال: ستُشغَّل الآيات المحمّلة فقط');
        }
      }
      // وضع "تحميل أولًا": افتح مدير التحميل على السورة إن لم تكن محمّلة كلها.
      // "Download first": open the download manager when the surah is not
      // fully downloaded.
      if (!kIsWeb &&
          !resume &&
          context != null &&
          isConnected &&
          state.ayahPlaybackMode.value == AyahPlaybackMode.downloadFirst &&
          localIndexes.length < totalAyahs) {
        // لا مؤشر انتظار في المشغّل والنافذة مفتوحة.
        state.isAudioPreparing.value = false;
        final bool isDark = isDarkMode ??
            MediaQuery.of(context).platformBrightness == Brightness.dark;
        final _AyahSheetResult? result = await _showAyahDownloadSheet(
          context,
          initialSurahToDownload: surah.surahNumber,
          playSurahNumber: surah.surahNumber,
          style: ayahDownloadManagerStyle,
          ayahStyle: ayahAudioStyle,
          isDark: isDark,
        );
        if (requestId != state.playRequestId) return;
        if (result == _AyahSheetResult.playNow) {
          streamWithoutSaving = true;
        } else {
          // اكتمل التحميل (وأُغلقت النافذة تلقائيًا) أو أغلقها المستخدم:
          // شغّل فقط إن صارت السورة كلها محمّلة.
          final Set<int> nowLocal = await _localAyahFiles(surah.surahNumber);
          if (nowLocal.length < totalAyahs) {
            log('Download manager closed before the surah was downloaded',
                name: 'AudioController');
            return;
          }
          localIndexes
            ..clear()
            ..addAll(nowLocal);
        }
        state.isAudioPreparing.value = true;
      }

      log('TIMER: after download check for surah $currentSurahNumber: ${sw.elapsedMilliseconds} ms',
          name: 'AudioTimer');
      if (requestId != state.playRequestId) return;

      // أوقف أي تشغيل قائم، وألغِ جميع الاشتراكات القديمة قبل إعداد قائمة جديدة
      await state.audioPlayer.stop();
      state.cancelAllSubscriptions();

      // إنشاء مصادر الصوت / Create audio sources
      // نمط "نافذة صغيرة" يتوسع تدريجيًا حسب تقدّم التشغيل، على كل المنصات.
      // على الويب كان بناء قائمة بكل آيات السورة دفعة واحدة (286 مصدرًا للبقرة) يجمّد الصفحة.
      // A small window that grows as playback advances, on every platform.
      const int windowSize = 4; // عدد الآيات المحمّلة في كل مرة

      // هذا الفهرس هو أول آية داخل قائمة التشغيل الفعلية (قد يكون 0 أو آية في منتصف السورة)
      final int playlistStartAyahIndex = initialIndex;
      final int remainingAyahs = playableEnd - initialIndex;
      final int batchCount =
          remainingAyahs < windowSize ? remainingAyahs : windowSize;

      final String? directoryPath = kIsWeb ? null : (await state.dir).path;
      final List<MediaItem> mediaItems = mediaItemsForCurrentSurah;
      // احسب الروابط مرة واحدة: استدعاء selectedSurahAyahsUrls لكل آية يعيد
      // بناء القائمة كاملة (O(n²)) فيتأخر بدء التشغيل ثوانٍ في السور الطويلة.
      // Build the URLs once: asking for them per ayah rebuilt the whole list.
      final List<String> ayahsUrls = selectedSurahAyahsUrls;

      // حفظ الآيات في الخلفية متقدّمًا على التشغيل (ليس على الويب أو دون اتصال).
      // Save upcoming ayahs in the background (not on web, not offline).
      final bool saveInBackground = isConnected &&
          !streamWithoutSaving &&
          state.ayahPlaybackMode.value == AyahPlaybackMode.streamAndSave &&
          _shouldSaveWhilePlaying;
      final AyahPrefetcher? prefetcher = !saveInBackground
          ? null
          : AyahPrefetcher(
              count: totalAyahs,
              available: localIndexes,
              start: initialIndex,
              fetch: (i, cancelToken) => AudioFileFetcher.fetch(
                ayahsUrls[i],
                join(directoryPath!, ayahsFilesNames[i]),
                cancelToken: cancelToken,
                // لاحقة مختلفة عن تنزيلات مدير التحميل حتى لا يتداخلا.
                tempSuffix: _prefetchTempSuffix,
              ),
              onSaved: (i) {
                state.ayahsDownloadStatus[surah.ayahs[i].ayahUQNumber] = true;
                update(['ayahDownloadManager']);
              },
            );

      // آية محلية عند وجود ملفها، وإلا بث مباشر من الشبكة.
      Future<AudioSource> sourceAt(int i) async {
        final MediaItem tag = mediaItems[i];
        final bool isLocal =
            !kIsWeb && (prefetcher?.isAvailable(i) ?? localIndexes.contains(i));
        if (!isLocal) {
          return _remoteAyahSource(ayahsUrls[i], ayahsFilesNames[i], tag);
        }
        return AudioSource.file(
          join(directoryPath!, ayahsFilesNames[i]),
          tag: tag,
        );
      }

      final List<AudioSource> audioSources = await Future.wait([
        for (var i = 0; i < batchCount; i++) sourceAt(initialIndex + i),
      ]);
      if (requestId != state.playRequestId) {
        prefetcher?.cancel();
        return;
      }

      log('Created initial window of $batchCount ayahs (from index $initialIndex) out of $totalAyahs for surah $currentSurahNumber.',
          name: 'AudioController');

      // تعيين مصدر الصوت مع الفهرس الصحيح باستخدام واجهة playlist الحديثة
      state.loadedAyahUq = surah.ayahs[initialIndex].ayahUQNumber;
      await state.audioPlayer.setAudioSources(audioSources, initialIndex: 0);
      if (requestId != state.playRequestId) {
        prefetcher?.cancel();
        return;
      }
      state.ayahPrefetcher = prefetcher;
      prefetcher?.requestUpTo(initialIndex + _prefetchLookahead);

      log('TIMER: after setAudioSources for surah $currentSurahNumber: ${sw.elapsedMilliseconds} ms',
          name: 'AudioTimer');

      // إعدادات قائمة التشغيل: تعطيل العشوائي والتكرار لضمان انتقال تسلسلي
      await state.audioPlayer.setShuffleModeEnabled(false);
      await state.audioPlayer.setLoopMode(LoopMode.off);

      log('${'-' * 30} player is starting.. ${'-' * 30}',
          name: 'AudioController');

      // الاستماع لتغييرات الفهرس عبر sequenceStateStream (أوثق مع واجهة playlist)
      int? lastHandledIndex;
      int? lastHandledAyahUQ = state.currentAyahUniqueNumber.value;
      // آخر حدّ قابل للتشغيل، لاستخدامه مع نمط النافذة المتحركة
      final int totalAyahsCount = playableEnd;

      state._currentIndexSubscription =
          state.audioPlayer.sequenceStateStream.listen((sequenceState) async {
        final index = sequenceState.currentIndex;
        final currentIndex = (state.audioPlayer.currentIndex ?? 0);
        log('seq.index: $index | player.currentIndex: $currentIndex',
            name: 'index');
        if (index == null || index < 0 || index >= audioSources.length) {
          return;
        }
        // تجاهل التكرارات لنفس الفهرس لتقليل الضجيج
        if (lastHandledIndex == index) {
          return;
        }
        lastHandledIndex = index;

        // احسب الآية الفريدة قبل وبعد للتأكد من تبدّل الصفحة
        final prevAyahUQ = lastHandledAyahUQ;
        final effectiveAyahIndex = playlistStartAyahIndex + index;
        if (effectiveAyahIndex < 0 ||
            effectiveAyahIndex >= surah.ayahs.length) {
          return;
        }
        final newAyahUQ = surah.ayahs[effectiveAyahIndex].ayahUQNumber;
        // ابقَ متقدّمًا على التشغيل بعدد ثابت من الآيات.
        prefetcher?.requestUpTo(effectiveAyahIndex + _prefetchLookahead);
        lastHandledAyahUQ = newAyahUQ;

        // حدّث رقم الآية الحالية بحسب الفهرس الجديد
        state.currentAyahUniqueNumber.value = newAyahUQ;
        state.loadedAyahUq = newAyahUQ;

        // حدّث التحديد البصري للآية (مرة واحدة فقط عند تغيّر الآية)
        QuranCtrl.instance
            .toggleAyahSelection(state.currentAyahUniqueNumber.value);

        // إن تغيّرت الصفحة، حرّك صفحات المصحف بسلاسة
        // في وضع التمرير التلقائي لا نقلب الصفحة: التلاوة تتابع للآية التالية
        // والقائمة العمودية تتكفل بالتمرير، والمتحكم الأفقي غير متصل بأي عرض.
        if (prevAyahUQ != null) _followAyahPage(prevAyahUQ, newAyahUQ);

        // توسيع نافذة التشغيل تدريجيًا: إذا اقتربنا من نهاية القائمة الحالية
        // ولا تزال هناك آيات في السورة، أضف الآية التالية فقط
        {
          final int lastPlaylistGlobalIndex =
              playlistStartAyahIndex + audioSources.length - 1;
          final int currentGlobalIndex = playlistStartAyahIndex + index;

          // إذا تبقّى عدد قليل من الآيات في النافذة (مثلاً أقل من 2 أمامنا)
          // وما زال هناك آيات بعد نهاية القائمة الحالية، أضف آية واحدة فقط.
          if (lastPlaylistGlobalIndex < totalAyahsCount - 1 &&
              (lastPlaylistGlobalIndex - currentGlobalIndex) < 2) {
            final int nextGlobalIndex = lastPlaylistGlobalIndex + 1;
            if (nextGlobalIndex >= 0 && nextGlobalIndex < totalAyahsCount) {
              Future(() async {
                try {
                  final source = await sourceAt(nextGlobalIndex);
                  if (requestId != state.playRequestId) return;
                  await state.audioPlayer.addAudioSource(source);
                  audioSources.add(source);
                  log('Appended ayah at global index $nextGlobalIndex to playlist for surah $currentSurahNumber.',
                      name: 'AudioController');
                } catch (e) {
                  log('Error appending next window ayah for surah $currentSurahNumber: $e',
                      name: 'AudioController');
                }
              });
            }
          }
        }
        log('Current playing index: $index', name: 'AudioController');
      });

      state.isPlaying.value = true;
      // انتهت مرحلة تجهيز القائمة قبل البدء الفعلي
      state.isAudioPreparing.value = false;
      await state.audioPlayer.play();
      // play() يكتمل عند الإيقاف؛ إن أُوقف التشغيل أو استُبدل فلا تسجّل مستمعًا.
      if (requestId != state.playRequestId ||
          !identical(state.ayahPrefetcher, prefetcher)) {
        return;
      }

      log('TIMER: after play() for surah $currentSurahNumber: ${sw.elapsedMilliseconds} ms',
          name: 'AudioTimer');

      // استخدام اشتراك واحد لإدارة اكتمال قائمة التشغيل (نهاية السورة)
      state._playerStateSubscription =
          state.audioPlayer.playerStateStream.listen((d) async {
        if (d.processingState == ProcessingState.completed) {
          // اكتملت قائمة التشغيل الحالية
          log('Surah playlist completed. Stopping playback.',
              name: 'AudioController');
          state.isPlaying.value = false;
          await state.audioPlayer.stop();
        }
      });
    } catch (e) {
      state.isPlaying.value = false;
      log('Error in ayahs playFile: $e', name: 'AudioController');
      try {
        await state.audioPlayer.stop();
      } catch (_) {}

      // إظهار رسالة خطأ للمستخدم / Show error message to user
      _showAyahToast(context, 'خطأ في تشغيل الآيات: ${e.toString()}');
    } finally {
      // لا تترك حالة "جارِ التحضير" عالقة في أي مسار خروج.
      state.isAudioPreparing.value = false;
    }
  }

  Future<bool> get validateBeforePlayAyah async {
    // على الويب التشغيل يعتمد على الشبكة/المصدر المباشر
    if (kIsWeb) return true;

    final isConnected = InternetConnectionController.instance.isConnected;
    if (isConnected) return true;

    // Offline: اسمح بالتشغيل إذا كان الملف الحالي موجودًا أو السورة محمّلة بالكامل
    try {
      final dir = await state.dir;
      final filePath = join(dir.path, currentAyahFileName);
      if (await _hasContent(filePath)) return true;

      final isSurahDownloaded =
          await isAyahSurahFullyDownloaded(currentSurahNumber);
      return isSurahDownloaded;
    } catch (_) {
      return false;
    }
  }

  Future<void> playAyah(BuildContext context, int currentAyahUniqueNumber,
      {required bool playSingleAyah,
      AyahAudioStyle? ayahAudioStyle,
      AyahDownloadManagerStyle? ayahDownloadManagerStyle,
      bool? isDarkMode}) async {
    // getAyahUQNumber(QuranCtrl.instance.state.currentPageNumber.value - 1);
    final int surahNumber = QuranCtrl.instance
        .getSurahDataByAyahUQ(currentAyahUniqueNumber)
        .surahNumber;
    if (_isSurahMissing(context, _ayahReader, surahNumber)) {
      // تلاوة جارية بصوت القارئ السابق، أو تحضير بدأه زر التشغيل.
      if (state.audioPlayer.playing) await pausePlayer();
      state.isAudioPreparing.value = false;
      return;
    }
    if (!await validateBeforePlayAyah) {
      ToastUtils().showToast(
          context,
          ayahAudioStyle?.noInternetConnectionText ??
              'لا يوجد اتصال بالإنترنت');
      return;
    } else {
      // التحقق من إمكانية التشغيل / Check if playback is allowed
      if (!await canPlayAudio()) {
        state.isAudioPreparing.value = false;
        return;
      }
      log('Playing single ayah: $currentAyahUniqueNumber',
          name: 'AudioController');

      // فعّل حالة التحضير هنا ليعمل المؤشر مع أي مصدر استدعاء (زر القائمة أو زر الآية)
      state.isAudioPreparing.value = true;

      log('isDarkMode: $isDarkMode', name: 'AudioController');

      state.playSingleAyahOnly = playSingleAyah;
      state.currentAyahUniqueNumber.value = currentAyahUniqueNumber;
      // تعطيل حفظ موضع السورة عند تشغيل الآيات
      disableSurahPositionSaving();
      QuranCtrl.instance.isShowControl.value = true;
      // أوقف أي تشغيل قائم لتجنّب عاديات إعادة التشغيل
      if (state.audioPlayer.playing) await pausePlayer();
      Future.delayed(
        const Duration(milliseconds: 400),
        () => QuranCtrl.instance.state.isPlayExpanded.value = true,
      );

      // قراءة MediaQuery قبل أي await إضافي لتجنب lint عبر async gaps.
      final bool isDark = isDarkMode ??
          MediaQuery.of(context).platformBrightness == Brightness.dark;
      if (playSingleAyah) {
        await _playSingleAyahFile(
          context,
          currentAyahUniqueNumber,
          ayahAudioStyle: ayahAudioStyle ??
              AyahAudioStyle.defaults(isDark: isDark, context: context),
        );
      } else {
        await _playAyahsFile(
          context,
          currentAyahUniqueNumber,
          ayahAudioStyle: ayahAudioStyle ??
              AyahAudioStyle.defaults(isDark: isDark, context: context),
          ayahDownloadManagerStyle: ayahDownloadManagerStyle,
          isDarkMode: isDark,
        );
      }
    }
  }

  Future<void> _skipNextAyah(
      BuildContext? context, int ayahUniqueNumber) async {
    if (state.playSingleAyahOnly) await pausePlayer();
    if (ayahUniqueNumber >= QuranCtrl.instance.state.allAyahs.length ||
        isLastAyahInSurah) {
      return;
    }
    return _moveToAyah(context, forward: true);
  }

  Future<void> _skipPreviousAyah(
      BuildContext? context, int ayahUniqueNumber) async {
    if (state.playSingleAyahOnly) await pausePlayer();
    if (ayahUniqueNumber == 1 || isFirstAyahInSurah) {
      return;
    }
    return _moveToAyah(context, forward: false);
  }

  Future<void> skipNextAyah(BuildContext context, int ayahUniqueNumber) =>
      _skipNextAyah(context, ayahUniqueNumber);

  Future<void> skipPreviousAyah(BuildContext context, int ayahUniqueNumber) =>
      _skipPreviousAyah(context, ayahUniqueNumber);

  /// زرا التالي والسابق في شاشة القفل أثناء تلاوة الآيات. يبدآن من الآية
  /// المسموعة ولو تصفّح القارئ صفحة أخرى.
  ///
  /// Lock screen next/previous while ayahs play, starting from the ayah being
  /// heard even if the reader browsed to another page.
  Future<void> _skipLoadedAyah({required bool forward}) {
    final int ayahUq = state.loadedAyahUq!;
    state.currentAyahUniqueNumber.value = ayahUq;
    return forward
        ? _skipNextAyah(null, ayahUq)
        : _skipPreviousAyah(null, ayahUq);
  }

  /// ينتقل إلى الآية المجاورة ويشغّلها. [context] للتنبيهات وحدها، وهو null
  /// عند الطلب من شاشة القفل.
  Future<void> _moveToAyah(BuildContext? context,
      {required bool forward}) async {
    final AudioPlayer player = state.audioPlayer;
    final int from = state.currentAyahUniqueNumber.value;
    final int to = forward ? from + 1 : from - 1;
    final bool single = state.playSingleAyahOnly;
    final bool canSeek = forward ? player.hasNext : player.hasPrevious;
    // قائمة التلاوة تبدأ من الآية التي اختارها المستخدم، فما قبلها ليس فيها.
    // من داخل التطبيق والمشغّل متوقف يكفي نقل التحديد حتى يضغط تشغيل.
    final bool rebuild = !single &&
        !canSeek &&
        state.loadedAyahUq != null &&
        (context == null || player.playing);
    if (rebuild && !await _isAyahReachable(to)) {
      _showAyahToast(context, 'لا يوجد اتصال بالإنترنت');
      return;
    }

    state.currentAyahUniqueNumber.value = to;
    QuranCtrl.instance.toggleAyahSelection(to, forceAddition: true);
    // قبل اكتمال التحميل، كي تتابع الضغطة التالية من هذه الآية.
    if (state.loadedAyahUq != null && (single || canSeek || rebuild)) {
      state.loadedAyahUq = to;
    }
    if (single) {
      _followAyahPage(from, to);
      return _changeSource(() => _playSingleAyahFile(context, to));
    }
    if (rebuild) {
      state.invalidatePlayRequests();
      return _changeSource(() => _playAyahsFile(context, to, resume: true));
    }
    return forward ? player.seekToNext() : player.seekToPrevious();
  }

  /// هل يمكن تشغيل الآية الآن: ملفها محفوظ أو الشبكة متاحة؟
  Future<bool> _isAyahReachable(int ayahUq) async {
    if (kIsWeb || InternetConnectionController.instance.isConnected) {
      return true;
    }
    final SurahModel surah = QuranCtrl.instance.getSurahDataByAyahUQ(ayahUq);
    final AyahModel ayah =
        surah.ayahs.firstWhere((a) => a.ayahUQNumber == ayahUq);
    return _hasContent(join((await state.dir).path,
        _ayahFileNameFor(surah.surahNumber, ayah.ayahNumber)));
  }

  /// يقلب المصحف إلى صفحة الآية [to] إن اختلفت عن صفحة [from].
  ///
  /// لا تُنتظر الحركة: في الخلفية لا تُرسم إطارات فلا تنتهي حتى يعود التطبيق،
  /// ولذلك يُستعمل فيها الانتقال الفوري.
  void _followAyahPage(int from, int to) {
    final quranCtrl = QuranCtrl.instance;
    final int page = quranCtrl.getPageNumberByAyahUqNumber(to);
    if (page == quranCtrl.getPageNumberByAyahUqNumber(from)) return;
    if (_isAutoScrollActive || !quranCtrl.quranPagesController.hasClients) {
      return;
    }
    // المتحكم يستقبل فهرسًا صفريًا
    if (!WidgetsBinding.instance.framesEnabled) {
      quranCtrl.quranPagesController.jumpToPage(page - 1);
      return;
    }
    unawaited(quranCtrl.quranPagesController.animateToPage(page - 1,
        duration: const Duration(milliseconds: 600), curve: Curves.easeInOut));
  }

  void _showAyahToast(BuildContext? context, String message) {
    final BuildContext? target = context ?? Get.context;
    if (target != null) ToastUtils().showToast(target, message);
  }

  Future<void> moveToNextPage({int? customPageIndex}) {
    // لا حركة صفحات في وضع التمرير التلقائي أو دون عرض متصل بالمتحكم
    if (_isAutoScrollActive ||
        !QuranCtrl.instance.quranPagesController.hasClients) {
      return Future.value();
    }
    return QuranCtrl.instance.quranPagesController.animateToPage(
        (customPageIndex ?? QuranCtrl.instance.state.currentPageNumber.value),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut);
  }

  Future<void> moveToPreviousPage({bool withScroll = true}) {
    // لا حركة صفحات في وضع التمرير التلقائي أو دون عرض متصل بالمتحكم
    if (_isAutoScrollActive ||
        !QuranCtrl.instance.quranPagesController.hasClients) {
      return Future.value();
    }
    return QuranCtrl.instance.quranPagesController.animateToPage(
        (QuranCtrl.instance.state.currentPageNumber.value - 2),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut);
  }

  /// تحديث خريطة الآيات المحملة - Update downloaded ayahs map
  Future<void> _updateDownloadedAyahsMap() async {
    if (kIsWeb) {
      for (final surah in QuranCtrl.instance.surahs) {
        for (final ayah in surah.ayahs) {
          state.ayahsDownloadStatus[ayah.ayahUQNumber] = false;
        }
      }
      update(['ayahDownloadManager']);
      return;
    }
    final dir = await state.dir;
    final surahs = QuranCtrl.instance.surahs;
    for (final surah in surahs) {
      // بُدّلت الرواية أثناء الفحص: الأرقام لم تعد لهذه السور.
      if (!identical(surahs, QuranCtrl.instance.surahs)) return;
      final List<String> paths = [
        for (final ayah in surah.ayahs)
          join(dir.path, _ayahFileNameFor(surah.surahNumber, ayah.ayahNumber)),
      ];
      // فحص آيات السورة بالتوازي بدل 6236 فحصًا متتاليًا.
      final List<bool> found = await Future.wait(paths.map(_hasContent));
      if (!identical(surahs, QuranCtrl.instance.surahs)) return;
      for (var i = 0; i < surah.ayahs.length; i++) {
        final int uq = surah.ayahs[i].ayahUQNumber;
        bool downloaded = found[i];
        if (!downloaded && state.ayahsDownloadStatus[uq] == true) {
          // قد يكون تنزيل جارٍ قد أكمل الملف بعد فحصه: أعد التحقق قبل الكتابة
          // فوق "محمّل" بـ"غير محمّل".
          // A download may have finished after this file was checked: check
          // again before overwriting "downloaded" with "missing".
          downloaded = await _hasContent(paths[i]);
        }
        state.ayahsDownloadStatus[uq] = downloaded;
      }
    }
    // تحديث واجهة مدير تنزيل الآيات بعد المزامنة
    update(['ayahDownloadManager']);
  }

  /// حالة تحميل آيات السورة بالكامل حسب القارئ الحالي
  Future<bool> isAyahSurahFullyDownloaded(int surahNumber) async {
    if (kIsWeb) return false;
    final key = 'surah_$surahNumberـ${readerKey(state.ayahReaderIndex.value)}';

    // اقرأ من الكاش أولاً - فوري وبدون تأخير
    final cached = state.box.read<bool>(key);
    if (cached == true) {
      return true; // ارجع مباشرة من الكاش
    }

    // فقط إذا لم يكن في الكاش، تحقق من الملفات
    try {
      final surah = QuranCtrl.instance.surahs
          .firstWhere((s) => s.surahNumber == surahNumber);
      if ((await _localAyahFiles(surahNumber)).length != surah.ayahs.length) {
        state.box.write(key, false);
        return false;
      }
      // كل الملفات موجودة - احفظ في الكاش
      state.box.write(key, true);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// فهارس الآيات التي ملفاتها المحلية موجودة وصالحة (غير فارغة) لسورة معيّنة.
  ///
  /// Indexes of the surah's ayahs that have a usable (non-empty) local file.
  /// Empty files left by interrupted downloads are not counted.
  Future<Set<int>> _localAyahFiles(int surahNumber) async {
    final result = <int>{};
    if (kIsWeb) return result;
    try {
      final surah = QuranCtrl.instance.surahs
          .firstWhere((s) => s.surahNumber == surahNumber);
      final dir = await state.dir;
      final List<bool> found = await Future.wait([
        for (final ayah in surah.ayahs)
          _hasContent(
              join(dir.path, _ayahFileNameFor(surahNumber, ayah.ayahNumber))),
      ]);
      for (var i = 0; i < found.length; i++) {
        if (found[i]) result.add(i);
      }
    } catch (e) {
      log('Could not inspect local ayah files for surah $surahNumber: $e',
          name: 'AudioController');
    }
    return result;
  }

  /// اسم ملف الآية لقارئ الآيات الحالي (حسب مصدر الروابط)
  String _ayahFileNameFor(int surahNumber, int ayahNumberInSurah) {
    if (ReadersConstants.activeAyahReaders[state.ayahReaderIndex.value].url ==
        ReadersConstants.ayahs1stSource) {
      // المصدر الأول يعتمد على الرقم الفريد للآية
      final aq = QuranCtrl.instance.surahs
          .firstWhere((s) => s.surahNumber == surahNumber)
          .ayahs[ayahNumberInSurah - 1]
          .ayahUQNumber;
      return '$ayahReaderValue/$aq.mp3';
    } else {
      final s = surahNumber.toString().padLeft(3, '0');
      final a = ayahNumberInSurah.toString().padLeft(3, '0');
      return '$ayahReaderValue/$s$a.mp3';
    }
  }

  /// بدء تحميل آيات سورة معيّنة بالكامل (متسلسلًا) مع تحديث الحالة
  Future<void> startDownloadAyahSurah(int surahNumber,
      {BuildContext? context}) async {
    if (kIsWeb) {
      // على الويب لا ندير تنزيلات محلية
      return;
    }
    if (_isSurahMissing(context, _ayahReader, surahNumber)) return;
    // منع تشغيل صوت أثناء التحميل لتجنّب إلغاء التحميل
    await state.audioPlayer.pause();
    state.isPlaying.value = false;
    // أوقف حفظ الآيات في الخلفية حتى لا يكتب في ملفات هذه الدفعة.
    state.cancelAyahPrefetch();

    try {
      // علّم أن هناك تحميل جارٍ لهذه السورة تحديدًا
      state.currentDownloadingAyahSurahNumber.value = surahNumber;
      state.isDownloading.value = true;
      final surah = QuranCtrl.instance.surahs
          .firstWhere((s) => s.surahNumber == surahNumber);
      final ayahs = surah.ayahs;
      state.snackBarShownForBatch = false;
      state.cancelRequested.value = false;

      // تحميل متسلسل لضمان ثبات cancelToken والحالة
      var consecutiveFailures = 0;
      for (final ayah in ayahs) {
        if (state.cancelRequested.value) {
          log('تم طلب إيقاف التحميل - إيقاف فوري للدُفعة');
          // حدّث الواجهة لإخفاء زر الإيقاف وإعادة تفعيل أزرار التحميل
          update(['ayahDownloadManager']);
          break;
        }
        final fileName = _ayahFileNameFor(surahNumber, ayah.ayahNumber);
        final url = ReadersConstants
            .activeAyahReaders[state.ayahReaderIndex.value]
            .ayahUrl(fileName);
        final saved = await _downloadFileIfNotExist(url, fileName,
            setDownloadingStatus: false,
            context: context,
            ayahUqNumber: ayah.ayahUQNumber);
        if (saved == null) {
          // شبكة ضعيفة/منقطعة: لا فائدة من تكرار الانتظار لكل آية تالية.
          consecutiveFailures++;
          if (consecutiveFailures >= 2 ||
              !InternetConnectionController.instance.isConnected) {
            log('إيقاف تحميل آيات السورة $surahNumber بعد فشل التنزيل',
                name: 'AudioController');
            break;
          }
        } else {
          consecutiveFailures = 0;
        }
        // تحديث الواجهة بعد كل آية تُحمّل لإظهار التقدم
        update(['ayahDownloadManager']);
      }

      // تحقّق نهائي قبل وضع علامة مكتمل
      if (await isAyahSurahFullyDownloaded(surahNumber)) {
        log('تم تحميل جميع آيات السورة $surahNumber بالكامل');
      }
    } catch (e) {
      log('Error downloading surah ayahs: $e', name: 'AudioController');
    } finally {
      // إعادة ضبط مؤشرات التحميل
      state.isDownloading.value = false;
      state.currentDownloadingAyahSurahNumber.value = -1;
      state.cancelRequested.value = false;
      // تحديث الواجهة بعد نهاية الدفعة
      update(['ayahDownloadManager']);
    }
  }

  /// حذف جميع ملفات آيات سورة معيّنة للقارئ الحالي
  Future<void> deleteAyahSurahDownloads(int surahNumber) async {
    if (kIsWeb) {
      // على الويب لا توجد ملفات لحذفها
      return;
    }
    // لا تدع الحفظ في الخلفية يعيد إنشاء ملفات تُحذف الآن.
    state.cancelAyahPrefetch();
    try {
      final surah = QuranCtrl.instance.surahs
          .firstWhere((s) => s.surahNumber == surahNumber);
      final dir = await state.dir;
      for (final ayah in surah.ayahs) {
        final fileName = _ayahFileNameFor(surahNumber, ayah.ayahNumber);
        final path = join(dir.path, fileName);
        // احذف معها أي ملفات مؤقتة تركها تنزيل انقطع بإغلاق التطبيق.
        for (final candidate in [
          path,
          '$path.part',
          '$path$_prefetchTempSuffix',
        ]) {
          final f = File(candidate);
          if (await f.exists()) {
            await f.delete();
          }
        }
        state.ayahsDownloadStatus[ayah.ayahUQNumber] = false;
        update(['ayahDownloadManager']);
      }
      final key =
          'surah_$surahNumberـ${readerKey(state.ayahReaderIndex.value)}';
      state.box.write(key, false);
      update(['ayahDownloadManager']);
    } catch (e) {
      log('Error deleting surah ayahs: $e', name: 'AudioController');
    }
  }

  /// عرض BottomSheet لإدارة تحميل آيات السور.
  ///
  /// Shows the ayah download manager. In [AyahPlaybackMode.downloadFirst] the
  /// play button opens it by itself; it is also available from the reciter
  /// dialog and for apps that want to open it explicitly.
  Future<void> showAyahDownloadManager(BuildContext? context,
          {int? initialSurahToDownload,
          AyahAudioStyle? ayahStyle,
          AyahDownloadManagerStyle? style,
          bool? isDark = false}) =>
      _showAyahDownloadSheet(context,
          initialSurahToDownload: initialSurahToDownload,
          ayahStyle: ayahStyle,
          style: style,
          isDark: isDark);

  /// يعرض مدير التحميل ويعيد سبب إغلاقه.
  ///
  /// عند تمرير [playSurahNumber] (من زر التشغيل في وضع "تحميل أولًا") يظهر زر
  /// "تشغيل الآن دون تحميل"، وتُغلق النافذة تلقائيًا بعد اكتمال تحميل تلك السورة.
  ///
  /// Shows the download manager and returns why it closed. With
  /// [playSurahNumber] (from the play button in "download first" mode) it shows
  /// a "Play now without downloading" button and closes by itself once that
  /// surah is fully downloaded.
  Future<_AyahSheetResult?> _showAyahDownloadSheet(BuildContext? context,
      {int? initialSurahToDownload,
      int? playSurahNumber,
      AyahAudioStyle? ayahStyle,
      AyahDownloadManagerStyle? style,
      bool? isDark = false}) async {
    // يُغلق النافذة بنتيجة، مرة واحدة فقط وما دامت مفتوحة.
    // Closes the sheet with a result, once, while it is still open.
    bool isOpen = true;
    void Function(_AyahSheetResult result)? closeSheet;
    void close(_AyahSheetResult result) {
      if (!isOpen) return;
      isOpen = false;
      closeSheet?.call(result);
    }

    Future<void> download(int surahNum, BuildContext ctx) async {
      if (state.isDownloading.value) return;
      await startDownloadAyahSurah(surahNum, context: ctx);
      if (playSurahNumber == surahNum &&
          await isAyahSurahFullyDownloaded(surahNum)) {
        close(_AyahSheetResult.downloaded);
      }
    }

    final VoidCallback? onPlayNow =
        playSurahNumber == null ? null : () => close(_AyahSheetResult.playNow);

    // ابحث عن سياق يحوي MediaQuery لتجنّب أخطاء debugCheckHasMediaQuery
    BuildContext? resolveBottomSheetContext(BuildContext? ctx) {
      try {
        if (ctx != null && MediaQuery.maybeOf(ctx) != null) return ctx;
      } catch (_) {}
      try {
        if (Get.context != null && MediaQuery.maybeOf(Get.context!) != null) {
          return Get.context!;
        }
      } catch (_) {}
      try {
        if (Get.overlayContext != null &&
            MediaQuery.maybeOf(Get.overlayContext!) != null) {
          return Get.overlayContext!;
        }
      } catch (_) {}
      try {
        if (Get.key.currentContext != null &&
            MediaQuery.maybeOf(Get.key.currentContext!) != null) {
          return Get.key.currentContext!;
        }
      } catch (_) {}
      return null;
    }

    final bool resolvedDark = isDark ?? true;
    BuildContext? sheetContext = resolveBottomSheetContext(context);
    final AyahDownloadManagerStyle resolvedStyle = style ??
        (sheetContext != null
            ? (AyahDownloadManagerTheme.of(sheetContext)?.style ??
                AyahDownloadManagerStyle.defaults(
                    isDark: resolvedDark, context: sheetContext))
            : AyahDownloadManagerStyle.defaults(
                isDark: resolvedDark, context: context ?? Get.context!));
    // إعادة محاولة بعد Frame واحد إذا لم يُعثر على سياق صالح أولاً
    if (sheetContext == null) {
      await Future.delayed(const Duration(milliseconds: 16));
      sheetContext = resolveBottomSheetContext(context);
    }

    // مُنشئ الواجهة حتى يُستخدم مع أي سياق صالح
    Widget buildSheet(BuildContext ctx) {
      log('AyahDownloadManagerStyle source=${style != null ? 'passed' : 'defaults'}',
          name: 'AudioController');
      final AyahAudioStyle as = ayahStyle ??
          AyahAudioStyle.defaults(isDark: resolvedDark, context: ctx);
      return AyahDownloadManagerSheet(
        onRequestDownload: (surahNum) => download(surahNum, ctx),
        onPlayNow: onPlayNow,
        onRequestDelete: (surahNum) async {
          await deleteAyahSurahDownloads(surahNum);
        },
        isSurahDownloadedChecker: (surahNum) =>
            isAyahSurahFullyDownloaded(surahNum),
        initialSurahToFocus: initialSurahToDownload,
        style: resolvedStyle,
        isDark: resolvedDark,
        ayahStyle: as,
      );
    }

    // حاول استخدام showModalBottomSheet بسياق آمن، وإلاFallback إلى Get.bottomSheet
    if (sheetContext != null) {
      final result = await showModalBottomSheet<_AyahSheetResult>(
        context: sheetContext,
        useRootNavigator: true,
        isScrollControlled: true,
        backgroundColor: resolvedStyle.backgroundColor,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
        builder: (ctx) {
          closeSheet = (r) => Navigator.of(ctx).pop(r);
          return buildSheet(sheetContext!);
        },
      );
      isOpen = false;
      return result;
    } else {
      // كحل أخير، استخدم Get.bottomSheet الذي يعتمد على overlay context داخليًا
      final fallbackCtx =
          Get.context ?? Get.overlayContext ?? Get.key.currentContext;
      if (fallbackCtx == null) {
        log('No valid context found for bottom sheet. Skipping display.',
            name: 'AudioController');
        // محاولة إعلام المستخدم بتوست إن توفر سياق ممرّر أصلاً
        if (context != null) {
          try {
            ToastUtils().showToast(context, 'تعذّر فتح مدير تنزيل الآيات الآن');
          } catch (_) {}
        }
        return null;
      }
      final AyahDownloadManagerStyle resolvedStyle = style ??
          AyahDownloadManagerStyle.defaults(
              isDark: resolvedDark, context: fallbackCtx);
      final AyahAudioStyle as = ayahStyle ??
          AyahAudioStyle.defaults(isDark: resolvedDark, context: fallbackCtx);
      closeSheet = (r) => Get.back(result: r);
      final result = await Get.bottomSheet<_AyahSheetResult>(
        AyahDownloadManagerSheet(
          // قد لا يتوفر سياق هنا؛ التحميل لا يحتاج سياقًا إلا للتوستات
          onRequestDownload: (surahNum) => download(surahNum, fallbackCtx),
          onPlayNow: onPlayNow,
          onRequestDelete: (surahNum) async {
            await deleteAyahSurahDownloads(surahNum);
          },
          isSurahDownloadedChecker: (surahNum) =>
              isAyahSurahFullyDownloaded(surahNum),
          initialSurahToFocus: initialSurahToDownload,
          style: resolvedStyle,
          isDark: resolvedDark,
          ayahStyle: as,
        ),
        isScrollControlled: true,
        backgroundColor: AppColors.getBackgroundColor(resolvedDark),
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(16))),
      );
      isOpen = false;
      return result;
    }
  }
}

/// سبب إغلاق مدير التحميل المفتوح من زر التشغيل.
/// Why the download manager opened by the play button was closed.
enum _AyahSheetResult {
  /// اكتمل تحميل السورة. / The surah finished downloading.
  downloaded,

  /// اختار المستخدم التشغيل دون تحميل. / The user chose to play without it.
  playNow,
}
