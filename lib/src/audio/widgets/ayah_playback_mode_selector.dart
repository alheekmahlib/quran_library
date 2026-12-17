part of '../audio.dart';

/// اختيار طريقة تشغيل آيات السورة، وخيار الحفظ عبر بيانات الجوال.
/// يظهر أعلى مدير تحميل الآيات ما لم يمنعه المطوّر عبر `configureAyahPlayback`.
///
/// Picks how a surah's ayahs are played, plus the mobile-data saving switch.
/// Shown at the top of the ayah download manager unless the developer turned
/// it off with `configureAyahPlayback`.
class AyahPlaybackModeSelector extends StatelessWidget {
  const AyahPlaybackModeSelector({
    super.key,
    required this.style,
    required this.isDark,
  });

  final AyahDownloadManagerStyle style;
  final bool isDark;

  @override
  Widget build(BuildContext context) {
    final audioCtrl = AudioCtrl.instance;
    final Color primary =
        style.downloadBackground ?? Theme.of(context).colorScheme.primary;
    final Color textColor = AppColors.getTextColor(isDark);

    return Obx(() {
      if (kIsWeb || !audioCtrl.state.allowUserToChangeAyahPlayback.value) {
        return const SizedBox.shrink();
      }
      final AyahPlaybackMode mode = audioCtrl.state.ayahPlaybackMode.value;
      final String description = switch (mode) {
        AyahPlaybackMode.downloadFirst => style.downloadFirstModeDescription ??
            'تظهر هذه النافذة لتحميل السورة، ثم يبدأ التشغيل تلقائيًا بعد اكتمال التحميل.',
        AyahPlaybackMode.streamAndSave => style.streamAndSaveModeDescription ??
            'يبدأ التشغيل فورًا، وتُحفظ الآيات القادمة أثناء الاستماع لتصبح متاحة دون اتصال.',
        AyahPlaybackMode.streamOnly => style.streamOnlyModeDescription ??
            'يبدأ التشغيل فورًا من الإنترنت دون حفظ أي ملفات.',
      };

      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              style.playbackModeTitleText ?? 'طريقة تشغيل آيات السورة',
              style: QuranLibrary().cairoStyle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    height: 1.3,
                  ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<AyahPlaybackMode>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: AyahPlaybackMode.downloadFirst,
                  label: _label(style.downloadFirstModeText ?? 'تحميل أولًا'),
                ),
                ButtonSegment(
                  value: AyahPlaybackMode.streamAndSave,
                  label: _label(style.streamAndSaveModeText ?? 'تشغيل وحفظ'),
                ),
                ButtonSegment(
                  value: AyahPlaybackMode.streamOnly,
                  label: _label(style.streamOnlyModeText ?? 'تشغيل فقط'),
                ),
              ],
              selected: {mode},
              onSelectionChanged: (selection) =>
                  audioCtrl.setAyahPlaybackMode(selection.first),
              style: ButtonStyle(
                visualDensity: VisualDensity.compact,
                foregroundColor: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.selected)
                        ? Colors.white
                        : textColor),
                backgroundColor: WidgetStateProperty.resolveWith((states) =>
                    states.contains(WidgetState.selected) ? primary : null),
                side: WidgetStatePropertyAll(
                    BorderSide(color: primary.withValues(alpha: .5))),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: QuranLibrary().cairoStyle.copyWith(
                    fontSize: 12,
                    color: textColor.withValues(alpha: .7),
                    height: 1.4,
                  ),
            ),
            if (mode == AyahPlaybackMode.streamAndSave)
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                activeTrackColor: primary,
                value: audioCtrl.state.saveAyahsOnMobileData.value,
                onChanged: audioCtrl.setSaveAyahsOnMobileData,
                title: Text(
                  style.saveOnMobileDataText ??
                      'الحفظ أثناء الاستماع عبر بيانات الجوال',
                  style: QuranLibrary().cairoStyle.copyWith(
                        fontSize: 13,
                        color: textColor,
                        height: 1.3,
                      ),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _label(String text) => Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: QuranLibrary().cairoStyle.copyWith(fontSize: 12, height: 1.2),
      );
}

/// شريط يظهر عند فتح مدير التحميل من زر التشغيل في وضع "تحميل أولًا":
/// يوضّح أن السورة غير محمّلة ويتيح التشغيل فورًا دون تحميل.
///
/// Banner shown when the download manager is opened by the play button in
/// "download first" mode: explains the surah is not downloaded and offers to
/// play right away without downloading.
class AyahPlayNowBanner extends StatelessWidget {
  const AyahPlayNowBanner({
    super.key,
    required this.style,
    required this.isDark,
    required this.onPlayNow,
  });

  final AyahDownloadManagerStyle style;
  final bool isDark;
  final VoidCallback onPlayNow;

  @override
  Widget build(BuildContext context) {
    final Color primary =
        style.downloadBackground ?? Theme.of(context).colorScheme.primary;
    final Color textColor = AppColors.getTextColor(isDark);

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(style.progressRadius ?? 8),
        border: Border.all(color: primary.withValues(alpha: .3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            style.surahNotDownloadedText ??
                'آيات هذه السورة غير محمّلة بالكامل. حمّلها ليبدأ التشغيل تلقائيًا بعد اكتمال التحميل.',
            style: QuranLibrary().cairoStyle.copyWith(
                  fontSize: 13,
                  color: textColor,
                  height: 1.4,
                ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: OutlinedButton.icon(
              onPressed: onPlayNow,
              icon: Icon(Icons.play_arrow_rounded, color: primary),
              label: Text(
                style.playNowText ?? 'تشغيل الآن دون تحميل',
                style: QuranLibrary().cairoStyle.copyWith(
                      fontSize: 13,
                      color: primary,
                      fontWeight: FontWeight.bold,
                    ),
              ),
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
