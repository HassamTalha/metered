import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';

import 'data_use.dart';
import 'metered_platform.dart';

/// Linux with NetworkManager, which most desktops use.
class MeteredLinux extends MeteredPlatform {
  /// [connect] is there for tests.
  const MeteredLinux({this.connect = DBusClient.system});

  final DBusClient Function() connect;

  static void registerWith() => MeteredPlatform.instance = const MeteredLinux();

  static const _name = 'org.freedesktop.NetworkManager';

  @override
  Stream<DataUse> get changes {
    late final StreamController<DataUse> states;
    final client = connect();
    StreamSubscription<DBusPropertiesChangedSignal>? signals;

    Future<void> start() async {
      final manager = DBusRemoteObject(
        client,
        name: _name,
        path: DBusObjectPath('/org/freedesktop/NetworkManager'),
      );
      void send(DBusValue value) {
        if (!states.isClosed) states.add(_read(value.asUint32()));
      }

      try {
        send(await manager.getProperty(_name, 'Metered'));
        signals = manager.propertiesChanged.listen((signal) {
          if (signal.changedProperties['Metered'] case final value?) {
            send(value);
          }
        });
      } on DBusMethodResponseException {
        states.add(const DataUse()); // No NetworkManager here.
      } on SocketException {
        states.add(const DataUse()); // No D-Bus at all.
      }
    }

    states = StreamController(
      onListen: start,
      onCancel: () async {
        await signals?.cancel();
        await client.close();
      },
    );
    return states.stream;
  }

  // https://networkmanager.dev/docs/api/latest/nm-dbus-types.html#NMMetered
  static DataUse _read(int metered) => DataUse(
    metered: switch (metered) {
      1 || 3 => true, // Yes, and "probably".
      2 || 4 => false,
      _ => null,
    },
  );
}
