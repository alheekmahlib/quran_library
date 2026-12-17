part of '../../audio.dart';

/// طريقة تشغيل آيات السورة متتابعة (`playAyah(playSingleAyah: false)`)
/// عندما لا تكون آياتها محمّلة كلها.
///
/// How a surah's ayahs are played in sequence
/// (`playAyah(playSingleAyah: false)`) when not all of them are downloaded.
/// On web every mode streams, since nothing is stored there.
enum AyahPlaybackMode {
  /// يفتح مدير التحميل على السورة. يبدأ التشغيل تلقائيًا بعد اكتمال تحميلها،
  /// أو فورًا بالبث إن اختار المستخدم "تشغيل الآن دون تحميل". الوضع الافتراضي.
  ///
  /// Opens the download manager on the surah. Playback starts by itself once
  /// the surah is downloaded, or right away by streaming if the user picks
  /// "Play now without downloading". The default.
  downloadFirst,

  /// يبدأ فورًا: كل آية من ملفها المحلي إن وُجد وإلا بالبث، وتُحفظ الآيات
  /// القادمة في الخلفية فتصبح متاحة دون اتصال.
  ///
  /// Starts at once: each ayah plays from its local file when there is one and
  /// streams otherwise, while the next ayahs are saved in the background so
  /// they become available offline.
  streamAndSave,

  /// يبدأ فورًا بالبث ولا يحفظ أي ملف. الآيات المحمّلة سابقًا تُشغَّل من ملفاتها.
  ///
  /// Starts at once by streaming and saves nothing. Ayahs that are already
  /// downloaded still play from their files.
  streamOnly,
}
