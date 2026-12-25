part of '../../audio.dart';

extension SurahAudioStorage on AudioCtrl {
  /// -------- [Storage] ----------

  /// تحميل آخر سورة ومكان مستمع إليهما من التخزين المحلي
  void loadLastSurahAndPosition() {
    final int lastSurah = state.box.read(StorageConstants.lastSurah) ?? 1;
    final int selectedSurah =
        state.box.read(StorageConstants.selectedSurahIndex) ?? 0;
    final int lastPosition = state.box.read(StorageConstants.lastPosition) ?? 0;

    state.currentAudioListSurahNum.value = lastSurah;
    state.selectedSurahIndex.value = selectedSurah;
    state.lastPosition.value = lastPosition;

    log('Loaded last Surah index: ${state.selectedSurahIndex.value + 1}, last Surah ${state.currentAudioListSurahNum.value} position: ${state.lastPosition.value}');
  }

  void saveLastSurahListen(int? surahNumber) {
    state.box.write(StorageConstants.lastSurah,
        surahNumber ?? state.selectedSurahIndex.value + 1);
    state.box.write(
      StorageConstants.selectedSurahIndex,
      state.selectedSurahIndex.value,
    );
    log('Saved last Surah index: ${state.selectedSurahIndex.value + 1}, last Surah ${surahNumber ?? state.selectedSurahIndex.value + 1}');
  }

  void loadReaderIndex() {
    state.readersRecitation = QuranCtrl.instance.currentRecitation;
    int saved(String key, List<ReaderInfo> readers) {
      final int index = state.box.read(_perRecitation(key)) ?? 0;
      return index < readers.length ? index : 0;
    }

    state.surahReaderIndex.value = saved(
        StorageConstants.surahReaderIndex, ReadersConstants.activeSurahReaders);
    state.ayahReaderIndex.value = saved(
        StorageConstants.ayahReaderIndex, ReadersConstants.activeAyahReaders);
  }

  /// لكل رواية قارئها المحفوظ، فالعودة إلى حفص تعيد قارئه.
  String _perRecitation(String key) {
    final recitation = QuranCtrl.instance.currentRecitation;
    return recitation.isHafs ? key : '${key}_${recitation.name}';
  }
}
