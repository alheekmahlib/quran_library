part of '../../audio.dart';

/// إعدادات طريقة تشغيل آيات السورة وحفظها.
/// Settings for how a surah's ayahs are played, and their persistence.
extension AyahPlaybackSettings on AudioCtrl {
  /// يطبّق الإعدادات: اختيار المستخدم المحفوظ إن كان مسموحًا له بالتغيير،
  /// وإلا القيم الافتراضية التي ضبطها المطوّر.
  ///
  /// Applies the settings: the user's saved choice when the user may change
  /// it, otherwise the developer's defaults.
  void loadAyahPlaybackSettings() {
    if (!state.allowUserToChangeAyahPlayback.value) {
      state.ayahPlaybackMode.value = state.defaultAyahPlaybackMode;
      state.saveAyahsOnMobileData.value = state.defaultSaveAyahsOnMobileData;
      return;
    }
    final String? savedMode =
        state.box.read<String>(StorageConstants.ayahPlaybackMode);
    state.ayahPlaybackMode.value = AyahPlaybackMode.values.firstWhere(
      (m) => m.name == savedMode,
      orElse: () => state.defaultAyahPlaybackMode,
    );
    state.saveAyahsOnMobileData.value =
        state.box.read<bool>(StorageConstants.saveAyahsOnMobileData) ??
            state.defaultSaveAyahsOnMobileData;
  }

  /// يضبط القيم الافتراضية وهل يستطيع المستخدم تغييرها من واجهة المكتبة.
  /// Sets the defaults and whether users may change them from the library UI.
  void configureAyahPlayback({
    AyahPlaybackMode defaultMode = AyahPlaybackMode.downloadFirst,
    bool defaultSaveOnMobileData = false,
    bool allowUserToChange = true,
  }) {
    state.defaultAyahPlaybackMode = defaultMode;
    state.defaultSaveAyahsOnMobileData = defaultSaveOnMobileData;
    state.allowUserToChangeAyahPlayback.value = allowUserToChange;
    loadAyahPlaybackSettings();
  }

  /// يغيّر طريقة التشغيل ويحفظها. يسري التغيير من التشغيل التالي.
  /// Changes the playback mode and saves it; applies from the next playback.
  void setAyahPlaybackMode(AyahPlaybackMode mode) {
    state.ayahPlaybackMode.value = mode;
    state.box.write(StorageConstants.ayahPlaybackMode, mode.name);
  }

  /// هل تُحفظ الآيات في الخلفية عند الاتصال ببيانات الجوال (وضع
  /// [AyahPlaybackMode.streamAndSave])؟ يغيّر القيمة ويحفظها.
  ///
  /// Whether ayahs are saved in the background on mobile data (in
  /// [AyahPlaybackMode.streamAndSave]); changes and saves the value.
  void setSaveAyahsOnMobileData(bool enabled) {
    state.saveAyahsOnMobileData.value = enabled;
    state.box.write(StorageConstants.saveAyahsOnMobileData, enabled);
  }

  /// هل يُحفظ ما يُشغَّل الآن؟ في [AyahPlaybackMode.streamOnly] لا يُحفظ شيء، وفي
  /// [AyahPlaybackMode.streamAndSave] يُحترم خيار بيانات الجوال.
  ///
  /// Whether what is played now should be saved. Nothing is saved in
  /// [AyahPlaybackMode.streamOnly]; [AyahPlaybackMode.streamAndSave] honours
  /// the mobile-data setting.
  bool get _shouldSaveWhilePlaying {
    if (kIsWeb) return false;
    switch (state.ayahPlaybackMode.value) {
      case AyahPlaybackMode.streamOnly:
        return false;
      case AyahPlaybackMode.downloadFirst:
        return true;
      case AyahPlaybackMode.streamAndSave:
        return !InternetConnectionController.instance.isPhoneData ||
            state.saveAyahsOnMobileData.value;
    }
  }
}
