import 'dart:typed_data';

import 'package:dio/dio.dart';

/// مقطع من ملف mp3 على الشبكة، كآية من ملف سورتها.
///
/// يُكتب رابطًا واحدًا (`...002.mp3#bytes=10-20/30`) فيمر في كل مسارات التشغيل
/// والتنزيل كأي رابط، ويُطلب المقطع وحده لا الملف كله.
class Mp3Piece {
  const Mp3Piece({
    required this.url,
    required this.start,
    required this.end,
    required this.fileSize,
  });

  final String url;

  /// أول بايت من المقطع، وأول بايت بعده.
  final int start;
  final int end;

  /// حجم الملف الذي حُسبت المواضع عليه.
  final int fileSize;

  static final RegExp _format = RegExp(r'^(.+)#bytes=(\d+)-(\d+)/(\d+)$');

  /// المقطع الذي يصفه الرابط، أو null إذا كان رابط ملف كامل.
  static Mp3Piece? parse(String url) {
    final match = _format.firstMatch(url);
    if (match == null) return null;
    return Mp3Piece(
      url: match[1]!,
      start: int.parse(match[2]!),
      end: int.parse(match[3]!),
      fileSize: int.parse(match[4]!),
    );
  }

  @override
  String toString() => '$url#bytes=$start-$end/$fileSize';

  /// ينزّل المقطع. يرمي إذا تغيّر الملف على الخادم: مواضعه لا تصلح لغيره،
  /// وآية ناقصة أو غير المطلوبة أسوأ من لا صوت.
  Future<Uint8List> fetch(
    Dio dio, {
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) async {
    final response = await dio.get<List<int>>(
      url,
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Range': 'bytes=$start-${end - 1}'},
        validateStatus: (status) => status == 206,
      ),
    );
    final bytes = Uint8List.fromList(response.data!);
    // لا يصل هذا الترويس إلى الويب إلا إذا سمح به الخادم.
    final range = response.headers.value('content-range');
    if (bytes.length != end - start ||
        (range != null && !range.endsWith('/$fileSize'))) {
      throw FormatException('unexpected audio file: $url ($range)');
    }
    return bytes;
  }
}
