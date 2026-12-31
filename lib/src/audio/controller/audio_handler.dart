part of '../audio.dart';

class AudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  static final AudioHandler _instance = AudioHandler._internal();
  static AudioHandler get instance => _instance;

  final surahCtrl = AudioCtrl.instance;

  // final audioHandler = AudioService();

  AudioHandler._internal() {
    // الاستماع لتغيرات حالة التشغيل. يؤجَّل بثها إلى ما بعد أحداث اللحظة نفسها،
    // فخبر المكالمة قد يصل بعد خبر التوقف الذي سببته: انظر [onInterruption].
    // Reported after the events of the same moment, because the news of a call
    // may arrive after the pause it causes.
    surahCtrl.state.audioPlayer.playbackEventStream
        .listen((_) => Timer.run(_refreshState));

    // إضافة العنصر الصوتي الأولي
    mediaItem.add(surahCtrl.mediaItem);

    // شاشة القفل تعرض وسم المقطع الجاري: السورة، أو الآية في وضع الآيات.
    // لا يقرأ audio_service وسوم just_audio من تلقاء نفسه.
    // The lock screen shows the current source's tag (surah or ayah);
    // audio_service does not read just_audio tags by itself.
    surahCtrl.state.audioPlayer.sequenceStateStream
        .map((s) => s.currentSource?.tag)
        .where((tag) => tag is MediaItem)
        .cast<MediaItem>()
        // المساواة بالمعرّف وحده، ورقم السورة قد يطابق رقم الآية.
        .distinct(identical)
        // الوسم يحمل شعار لحظة إنشائه، وقد يمرّر التطبيق شعاره بعدها.
        // A tag keeps the art it was built with; the app may set its icon later.
        .listen((tag) =>
            mediaItem.add(tag.copyWith(artUri: surahCtrl.state.cachedArtUri)));

    if (defaultTargetPlatform == TargetPlatform.android) {
      AudioSession.instance.then(
          (session) => session.interruptionEventStream.listen(onInterruption));
    }
  }

  @override
  Future<void> play() async {
    log('Surah is playing');
    surahCtrl.state.isPlaying.value = true;
    await surahCtrl.state.audioPlayer.play();
  }

  @override
  Future<void> pause() async {
    log('Surah is paused');
    surahCtrl._cancelPendingStart();
    surahCtrl.state.isPlaying.value = false;
    await surahCtrl.state.audioPlayer.pause();
  }

  @override
  Future<void> skipToNext() async {
    if (surahCtrl.state.loadedAyahUq != null) {
      return surahCtrl._skipLoadedAyah(forward: true);
    }
    if (surahCtrl.state.currentAudioListSurahNum.value < 114) {
      await surahCtrl.playNextSurah();
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (surahCtrl.state.loadedAyahUq != null) {
      return surahCtrl._skipLoadedAyah(forward: false);
    }
    if (surahCtrl.state.currentAudioListSurahNum.value > 1) {
      await surahCtrl.playPreviousSurah();
    }
  }

  @override
  Future<void> seek(Duration position) =>
      surahCtrl.state.audioPlayer.seek(position);

  @override
  Future<void> stop() async {
    surahCtrl._cancelPendingStart();
    surahCtrl.state.isPlaying.value = false;
    await surahCtrl.state.audioPlayer.stop();
  }

  /// يوقف just_audio التلاوة عند المكالمة ويستأنفها بعدها. لو أُبلغ أندرويد
  /// بتوقفها لأخرج الخدمة من المقدمة، ثم رفض إعادتها عند الاستئناف في الخلفية.
  /// Android refuses to bring the service back to the foreground when playback
  /// resumes after a call, so it is not told about the short pause.
  @visibleForTesting
  Future<void> onInterruption(AudioInterruptionEvent event) async {
    final state = surahCtrl.state;
    if (event.type == AudioInterruptionType.duck) return;
    if (event.begin && event.type == AudioInterruptionType.pause) {
      if (!playbackState.value.playing) return;
      state._isInterrupted = true;
    } else {
      if (!state._isInterrupted) return;
      // قد يصل الحدث هنا قبل أن يستأنف just_audio التلاوة بسببه.
      await Future<void>.delayed(Duration.zero);
      state._isInterrupted = false;
    }
    _refreshState();
  }

  /// يعيد بث الحالة عند تغيّر [SurahState.isAboutToPlay]، إذ لا يصدر معها
  /// حدث من المشغّل.
  void _refreshState() => playbackState
      .add(_currentState(surahCtrl.state.audioPlayer.playbackEvent));

  /// تحويل حدث just_audio إلى حالة audio_service
  PlaybackState _currentState(PlaybackEvent event) {
    final player = surahCtrl.state.audioPlayer;
    // أثناء استبدال المقطع يتوقف المشغّل لحظة. لو أُبلغ بها أندرويد لأنهى خدمة
    // الصوت، ثم رفض إعادتها والتطبيق في الخلفية (أندرويد 12 فما فوق).
    // The player stops briefly while its source is swapped. Reporting that ends
    // the Android service, which cannot be restarted from the background.
    final waiting = surahCtrl.state.isAboutToPlay && !player.playing;
    final playing = player.playing || waiting;
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (playing) MediaControl.pause else MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: switch (player.processingState) {
        ProcessingState.idle ||
        ProcessingState.completed when surahCtrl.state.isAboutToPlay =>
          AudioProcessingState.loading,
        ProcessingState.idle => AudioProcessingState.idle,
        ProcessingState.loading => AudioProcessingState.loading,
        ProcessingState.buffering => AudioProcessingState.buffering,
        // حالة يبقى معها الوقت في شاشة القفل واقفًا.
        ProcessingState.ready when waiting => AudioProcessingState.buffering,
        ProcessingState.ready => AudioProcessingState.ready,
        ProcessingState.completed => AudioProcessingState.completed,
      },
      playing: playing,
      updatePosition: player.position,
      bufferedPosition: player.bufferedPosition,
      speed: player.speed,
      queueIndex: event.currentIndex,
    );
  }
}
