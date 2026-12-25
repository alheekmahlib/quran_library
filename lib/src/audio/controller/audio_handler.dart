part of '../audio.dart';

class AudioHandler extends BaseAudioHandler with QueueHandler, SeekHandler {
  static final AudioHandler _instance = AudioHandler._internal();
  static AudioHandler get instance => _instance;

  final surahCtrl = AudioCtrl.instance;

  // final audioHandler = AudioService();

  AudioHandler._internal() {
    // الاستماع لتغيرات حالة التشغيل
    surahCtrl.state.audioPlayer.playbackEventStream
        .map(_transformEvent)
        .pipe(playbackState);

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
        .listen(mediaItem.add);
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
    await surahCtrl.state.audioPlayer.stop();
  }

  /// تحويل حدث just_audio إلى حالة audio_service
  PlaybackState _transformEvent(PlaybackEvent event) {
    return PlaybackState(
      controls: [
        MediaControl.skipToPrevious,
        if (surahCtrl.state.audioPlayer.playing)
          MediaControl.pause
        else
          MediaControl.play,
        MediaControl.stop,
        MediaControl.skipToNext,
      ],
      systemActions: const {
        MediaAction.seek,
        MediaAction.seekForward,
        MediaAction.seekBackward,
      },
      androidCompactActionIndices: const [0, 1, 3],
      processingState: const {
        ProcessingState.idle: AudioProcessingState.idle,
        ProcessingState.loading: AudioProcessingState.loading,
        ProcessingState.buffering: AudioProcessingState.buffering,
        ProcessingState.ready: AudioProcessingState.ready,
        ProcessingState.completed: AudioProcessingState.completed,
      }[surahCtrl.state.audioPlayer.processingState]!,
      playing: surahCtrl.state.audioPlayer.playing,
      updatePosition: surahCtrl.state.audioPlayer.position,
      bufferedPosition: surahCtrl.state.audioPlayer.bufferedPosition,
      speed: surahCtrl.state.audioPlayer.speed,
      queueIndex: event.currentIndex,
    );
  }
}
