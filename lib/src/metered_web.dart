import 'dart:async';
import 'dart:js_interop';

import 'package:flutter_web_plugins/flutter_web_plugins.dart';

import 'data_use.dart';
import 'metered_platform.dart';

/// Browsers built on Chromium. Safari and Firefox do not tell anything.
class MeteredWeb extends MeteredPlatform {
  const MeteredWeb();

  static void registerWith(Registrar registrar) =>
      MeteredPlatform.instance = const MeteredWeb();

  @override
  Stream<DataUse> get changes {
    final connection = _navigator.connection;
    if (connection == null) return Stream.value(const DataUse());

    late final StreamController<DataUse> states;
    void send() => states.add(
      DataUse(
        // Wi-Fi can be a hotspot, and a browser does not say so.
        metered: connection.type == 'cellular' ? true : null,
        saver: connection.saveData,
      ),
    );
    final onChange = ((JSAny? _) => send()).toJS;
    states = StreamController(
      onListen: () {
        connection.addEventListener('change', onChange);
        send();
      },
      onCancel: () => connection.removeEventListener('change', onChange),
    );
    return states.stream;
  }
}

@JS('navigator')
external _Navigator get _navigator;

extension type _Navigator._(JSObject _) implements JSObject {
  external _Connection? get connection;
}

// https://wicg.github.io/netinfo/
extension type _Connection._(JSObject _) implements JSObject {
  external String? get type;
  external bool? get saveData;
  external void addEventListener(String name, JSFunction listener);
  external void removeEventListener(String name, JSFunction listener);
}
