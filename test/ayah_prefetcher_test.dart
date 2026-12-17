import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/src/audio/controller/ayah_prefetcher.dart';

void main() {
  test('ينزّل الآيات الناقصة تصاعديًا من موضع البدء حتى الحد المطلوب فقط',
      () async {
    final fetched = <int>[];
    final saved = <int>[];
    final prefetcher = AyahPrefetcher(
      count: 20,
      available: {4, 6},
      start: 3,
      fetch: (i, _) async {
        fetched.add(i);
        return true;
      },
      onSaved: saved.add,
    );

    await prefetcher.requestUpTo(8);

    expect(fetched, [3, 5, 7, 8]);
    expect(saved, [3, 5, 7, 8]);
    expect(prefetcher.isAvailable(8), isTrue);
    expect(prefetcher.isAvailable(9), isFalse);
  });

  test('رفع الحد أثناء العمل يكمل التنزيل دون عامل ثانٍ متوازٍ', () async {
    final fetched = <int>[];
    var active = 0;
    var maxActive = 0;
    final gate = Completer<void>();
    final prefetcher = AyahPrefetcher(
      count: 10,
      available: const {},
      fetch: (i, _) async {
        active++;
        maxActive = active > maxActive ? active : maxActive;
        if (i == 0) await gate.future;
        fetched.add(i);
        active--;
        return true;
      },
    );

    final first = prefetcher.requestUpTo(1);
    final second = prefetcher.requestUpTo(3);
    gate.complete();
    await Future.wait([first, second]);

    expect(fetched, [0, 1, 2, 3]);
    expect(maxActive, 1);
  });

  test('لا يتجاوز آخر آية في السورة', () async {
    final fetched = <int>[];
    final prefetcher = AyahPrefetcher(
      count: 3,
      available: const {},
      start: 1,
      fetch: (i, _) async {
        fetched.add(i);
        return true;
      },
    );

    await prefetcher.requestUpTo(100);
    expect(fetched, [1, 2]);
  });

  test('يتوقف بعد إخفاقين متتاليين ولا يعيد المحاولة', () async {
    final fetched = <int>[];
    final prefetcher = AyahPrefetcher(
      count: 10,
      available: const {},
      fetch: (i, _) async {
        fetched.add(i);
        return i == 0;
      },
    );

    await prefetcher.requestUpTo(9);
    expect(fetched, [0, 1, 2]);
    expect(prefetcher.isStopped, isTrue);

    await prefetcher.requestUpTo(9);
    expect(fetched, [0, 1, 2]);
  });

  test('الإلغاء يلغي التنزيل الجاري ويمنع ما بعده', () async {
    final fetched = <int>[];
    final started = Completer<CancelToken>();
    final release = Completer<void>();
    final prefetcher = AyahPrefetcher(
      count: 10,
      available: const {},
      fetch: (i, token) async {
        fetched.add(i);
        if (!started.isCompleted) started.complete(token);
        await release.future;
        return true;
      },
    );

    final done = prefetcher.requestUpTo(5);
    final token = await started.future;
    prefetcher.cancel();
    release.complete();
    await done;

    expect(token.isCancelled, isTrue);
    expect(fetched, [0]);
    // آية أُلغيت أثناء تنزيلها لا تُعدّ محفوظة.
    expect(prefetcher.isAvailable(0), isFalse);

    await prefetcher.requestUpTo(9);
    expect(fetched, [0]);
  });

  test('استثناء من دالة التنزيل يُعامل كإخفاق لا كتعطّل', () async {
    final prefetcher = AyahPrefetcher(
      count: 5,
      available: const {},
      fetch: (i, _) async => throw StateError('boom'),
    );

    await prefetcher.requestUpTo(4);
    expect(prefetcher.isStopped, isTrue);
  });
}
