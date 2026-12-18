import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran_library/src/service/connectivity_service.dart';

const _methodChannel = MethodChannel('dev.fluttercommunity.plus/connectivity');
const _eventChannel = EventChannel(
  'dev.fluttercommunity.plus/connectivity_status',
);

void main() {
  late List<String> current;
  late bool failCheck;
  MockStreamHandlerEventSink? events;

  setUp(() {
    current = ['wifi'];
    failCheck = false;
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_methodChannel, (_) async {
      if (failCheck) throw PlatformException(code: 'channel-error');
      return current;
    });
    messenger.setMockStreamHandler(
      _eventChannel,
      MockStreamHandler.inline(onListen: (_, sink) {
        events = sink;
      }),
    );
  });

  Future<InternetConnectionService> start(WidgetTester tester) async {
    final service = InternetConnectionService();
    addTearDown(service.dispose);
    await service.init();
    return service;
  }

  Future<void> sendToBackground(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  Future<void> bringToForeground(WidgetTester tester) async {
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
  }

  testWidgets('العودة من الخلفية تلتقط اتصالًا لم يصل حدثه', (tester) async {
    current = ['none'];
    final service = await start(tester);
    await tester.pump(const Duration(seconds: 4));
    expect(service.currentStatus, ConnectivityStatus.disconnected);

    await sendToBackground(tester);
    current = ['wifi']; // بلا حدث من المنصة
    await bringToForeground(tester);
    expect(service.currentStatus, ConnectivityStatus.connected);
  });

  testWidgets('العودة من الخلفية تلتقط انقطاعًا لم يصل حدثه', (tester) async {
    final service = await start(tester);
    expect(service.currentStatus, ConnectivityStatus.connected);

    await sendToBackground(tester);
    current = ['none'];
    await bringToForeground(tester);
    await tester.pump(const Duration(seconds: 4));
    expect(service.currentStatus, ConnectivityStatus.disconnected);
  });

  testWidgets('انقطاع معلّق عند الذهاب للخلفية لا يُبث بعد العودة', (
    tester,
  ) async {
    final service = await start(tester);
    final statuses = <ConnectivityStatus>[];
    service.connectionStream.listen(statuses.add);

    events!.success(['none']);
    await tester.pump(const Duration(seconds: 1));
    await sendToBackground(tester);
    await tester.pump(const Duration(seconds: 10));
    await bringToForeground(tester);
    await tester.pump(const Duration(seconds: 4));

    expect(statuses, isEmpty);
    expect(service.currentStatus, ConnectivityStatus.connected);
  });

  for (final (interfaces, expected) in [
    (['other'], ConnectivityStatus.connected),
    (['bluetooth'], ConnectivityStatus.connected),
    (['satellite'], ConnectivityStatus.phoneData),
    (['mobile', 'other'], ConnectivityStatus.phoneData),
    (['wifi', 'other'], ConnectivityStatus.connected),
  ]) {
    testWidgets('$interfaces تعني ${expected.name}', (tester) async {
      current = interfaces;
      final service = await start(tester);
      expect(service.currentStatus, expected);
    });
  }

  testWidgets('فشل فحص الشبكة لا يرمي من init ويُعاد تلقائيًا', (tester) async {
    failCheck = true;
    final service = await start(tester);
    expect(service.currentStatus, ConnectivityStatus.disconnected);

    await tester.pump(const Duration(seconds: 3)); // محاولة ثانية تفشل
    failCheck = false;
    await tester.pump(const Duration(seconds: 6));
    await tester.pump();
    expect(service.currentStatus, ConnectivityStatus.connected);
  });

  testWidgets('dispose قبل init وأثناء إعادة المحاولة آمن', (tester) async {
    InternetConnectionService().dispose();

    failCheck = true;
    final service = InternetConnectionService();
    await service.init();
    service.dispose();
    await tester.pump(const Duration(minutes: 2));
  });
}
