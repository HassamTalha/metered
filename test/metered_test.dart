import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metered/metered.dart';

const free = DataUse(metered: false, saver: false);
const paid = DataUse(metered: true, saver: false);

class FakeMetered extends MeteredPlatform {
  FakeMetered(this.now);

  DataUse now;
  int listening = 0;
  late StreamController<DataUse> _states;

  void change(DataUse use) => _states.add(now = use);

  @override
  Stream<DataUse> get changes => (_states = StreamController(
    onListen: () {
      listening++;
      _states.add(now);
    },
    onCancel: () => listening--,
  )).stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final realPlatform = MeteredPlatform.instance;
  tearDown(() => MeteredPlatform.instance = realPlatform);

  FakeMetered fake([DataUse now = free]) =>
      MeteredPlatform.instance = FakeMetered(now);

  test('holds back for a price or a wish, and not for a guess', () {
    expect(paid.shouldSave, isTrue);
    expect(const DataUse(metered: false, saver: true).shouldSave, isTrue);
    expect(free.shouldSave, isFalse);
    expect(const DataUse().shouldSave, isFalse);
  });

  test('checks once, and stops watching', () async {
    final platform = fake(paid);
    expect(await Metered.check(), paid);
    await pumpEventQueue();
    expect(platform.listening, 0);
    platform.now = free;
    expect(await Metered.check(), free, reason: 'never an old answer');
  });

  test('tells everybody the present state first, over one watch', () async {
    final platform = fake();
    final early = <DataUse>[], late = <DataUse>[];
    final first = Metered.changes.listen(early.add);
    await pumpEventQueue();
    platform.change(paid);
    await pumpEventQueue();
    final second = Metered.changes.listen(late.add);
    await pumpEventQueue();
    expect(platform.listening, 1);
    platform.change(paid); // The same again is not a change.
    platform.change(free);
    await pumpEventQueue();
    expect(early, [free, paid, free]);
    expect(late, [paid, free]);
    await first.cancel();
    expect(platform.listening, 1);
    await second.cancel();
    expect(platform.listening, 0);
  });

  test('can wait for a free connection', () async {
    final platform = fake(paid);
    var started = false;
    final download = Metered.changes
        .firstWhere((use) => !use.shouldSave)
        .then((_) => started = true);
    await pumpEventQueue();
    expect(started, isFalse);
    platform.change(free);
    await download;
    expect(started, isTrue);
  });

  test('knows nothing, and does not fail, without a phone', () async {
    expect(await Metered.check(), const DataUse());
  });

  test('reads what Android, iOS and macOS send', () async {
    const channel = MethodChannel('metered');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final calls = <String>[];
    Future<void> phoneSends(Map<String, bool?> state) =>
        messenger.handlePlatformMessage(
          'metered',
          channel.codec.encodeMethodCall(MethodCall('changed', state)),
          (_) {},
        );
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'start') {
        await phoneSends({'metered': null, 'saver': true});
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final seen = <DataUse>[];
    final watching = Metered.changes.listen(seen.add);
    await pumpEventQueue();
    await phoneSends({'metered': true, 'saver': false});
    await pumpEventQueue();
    await watching.cancel();
    await pumpEventQueue();
    expect(seen, [const DataUse(saver: true), paid]);
    expect(calls, ['start', 'stop']);
  });

  testWidgets('builds again when the connection changes', (tester) async {
    final platform = fake();
    await tester.pumpWidget(
      MeteredBuilder(
        initial: paid,
        builder: (context, use, child) => Text(
          use.shouldSave ? 'save' : 'go',
          textDirection: TextDirection.ltr,
        ),
      ),
    );
    expect(find.text('save'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('go'), findsOneWidget);
    platform.change(paid);
    await tester.pumpAndSettle();
    expect(find.text('save'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    expect(platform.listening, 0);
  });
}
