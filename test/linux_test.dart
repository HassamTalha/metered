@TestOn('linux')
library;

import 'dart:io';

import 'package:dbus/dbus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:metered/metered.dart';
import 'package:metered/src/metered_linux.dart';

const name = 'org.freedesktop.NetworkManager';

/// Answers like the real NetworkManager, on a bus of its own.
class FakeManager extends DBusObject {
  FakeManager() : super(DBusObjectPath('/org/freedesktop/NetworkManager'));

  int metered = 0;

  Future<void> change(int value) => emitPropertiesChanged(
    name,
    changedProperties: {'Metered': DBusUint32(metered = value)},
  );

  @override
  Future<DBusMethodResponse> getProperty(String interface, String property) =>
      Future.value(DBusGetPropertyResponse(DBusUint32(metered)));
}

void main() {
  late DBusServer server;
  late DBusAddress address;

  setUp(() async {
    server = DBusServer();
    address = await server.listenAddress(
      DBusAddress.unix(dir: Directory.systemTemp),
    );
  });
  tearDown(() => server.close());

  MeteredLinux linux() => MeteredLinux(connect: () => DBusClient(address));

  test('reads NetworkManager, and hears of changes', () async {
    final bus = DBusClient(address);
    addTearDown(bus.close);
    final manager = FakeManager();
    await bus.requestName(name);
    await bus.registerObject(manager);

    final seen = <bool?>[];
    final watching = linux().changes.listen((use) => seen.add(use.metered));
    Future<void> until(int count) async {
      while (seen.length < count) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    await until(1);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    for (final (index, value) in [1, 2, 3, 4].indexed) {
      await manager.change(value);
      await until(index + 2);
    }
    expect(seen, [null, true, false, true, false]);
    await watching.cancel();
  });

  test('knows nothing without NetworkManager', () async {
    expect(await linux().changes.first, const DataUse());
  });

  test('knows nothing without D-Bus', () async {
    final nowhere = DBusAddress.unix(path: '/tmp/there-is-no-bus-here');
    final platform = MeteredLinux(connect: () => DBusClient(nowhere));
    expect(await platform.changes.first, const DataUse());
  });
}
