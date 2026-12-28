part of '../../audio.dart';

extension SurahCtrlExtension on AudioCtrl {
  Future<void> playPreviousSurah() => _playAdjacentSurah(-1);

  Future<void> playNextSurah() => _playAdjacentSurah(1);

  /// ينتقل إلى السورة المجاورة، متجاوزًا ما لا تسجيل له عند القارئ.
  Future<void> _playAdjacentSurah(int step) async {
    state.isPlayingSurahsMode = true;
    enableSurahAutoNextListener();
    enableSurahPositionSaving();
    var surah = state.currentAudioListSurahNum.value + step;
    while (surah >= 1 && surah <= 114 && !_surahReader.hasSurah(surah)) {
      surah += step;
    }
    if (surah >= 1 && surah <= 114) {
      state.invalidatePlayRequests();
      final int requestId = state.playRequestId;
      await _changeSource(() async {
        // يُوقف أولًا كي لا يُسمع أول المصدر الجديد قبل ضبط موضعه.
        await state.audioPlayer.stop();
        state.selectedSurahIndex.value = surah - 1;
        state.isPlaying.value = true;
        saveLastSurahListen(surah);
        await updateMediaItemAndPlay();
        await changeAudioSource();
        // أوقفه المستخدم أو انتقل إلى سورة أخرى أثناء التحميل.
        if (requestId != state.playRequestId) return;
        _startPlayback();
      });
    } else if (state.audioPlayer.processingState == ProcessingState.completed) {
      // انتهت آخر سورة: لا يبقى ما يُستأنف، فتنتهي الخدمة وإشعارها.
      state.isPlaying.value = false;
      await state.audioPlayer.stop();
    } else {
      await state.audioPlayer.pause();
    }
  }

  Future<void> playSurah(
      {required BuildContext context,
      required int surahNumber,
      SurahAudioStyle? style}) async {
    if (_isSurahMissing(context, _surahReader, surahNumber)) return;
    final isConnected = InternetConnectionController.instance.isConnected;

    // إذا كانت نفس السورة محمّلة والمشغّل جاهز (إيقاف مؤقت)، استأنف فقط
    if (state.isPlayingSurahsMode &&
        state.loadedAyahUq == null &&
        state.currentAudioListSurahNum.value == surahNumber &&
        state.audioPlayer.processingState == ProcessingState.ready &&
        !state.audioPlayer.playing) {
      state.isPlaying.value = true;
      enableSurahAutoNextListener();
      enableSurahPositionSaving();
      await state.audioPlayer.play();
      return;
    }

    if (!isConnected && state.isSurahDownloadedByNumber(surahNumber).value) {
      state.isPlayingSurahsMode = true;
      state.selectedSurahIndex.value = surahNumber - 1;
      update(['CollSurahName']);
      await changeAudioSource();
      enableSurahAutoNextListener();
      enableSurahPositionSaving();
      state.isPlaying.value = true;
      await state.audioPlayer.play();
    } else if (!isConnected) {
      ToastUtils().showToast(context,
          style?.noInternetConnectionText ?? 'لا يوجد اتصال بالإنترنت');
    } else {
      // التحقق من إمكانية التشغيل / Check if playback is allowed
      if (!await canPlayAudio()) {
        return;
      }

      state.isPlayingSurahsMode = true;
      state.selectedSurahIndex.value = surahNumber - 1;
      update(['CollSurahName']);
      cancelDownload();
      // تعيين مصدر الصوت: محلي إذا محمّل، أو بث مباشر من الرابط
      await changeAudioSource();
      enableSurahAutoNextListener();
      enableSurahPositionSaving();
      state.isPlaying.value = true;
      await state.audioPlayer.play();
    }
  }

  Future<void> _addFileAudioSourceToPlayList(String filePath) async {
    state.downloadSurahsPlayList.add({
      state.currentAudioListSurahNum.value: AudioSource.file(
        filePath,
        tag: mediaItem,
      )
    });
  }
}
