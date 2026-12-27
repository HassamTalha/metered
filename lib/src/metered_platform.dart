import 'dart:async';

import 'package:flutter/services.dart';

import 'data_use.dart';

/// Where the answers come from. Put your own in [instance] for a test or a demo.
abstract class MeteredPlatform {
  const MeteredPlatform();

  /// The one that is used now.
  static MeteredPlatform instance = const ChannelMetered();

  /// Has to give the present state as soon as somebody listens.
  Stream<DataUse> get changes;
}

/// Android, iOS and macOS.
class ChannelMetered extends MeteredPlatform {
  const ChannelMetered();

  static const _channel = MethodChannel('metered');

  @override
  Stream<DataUse> get changes {
    late final StreamController<DataUse> states;
    states = StreamController(
      onListen: () {
        _channel.setMethodCallHandler((call) async {
          final state = call.arguments as Map<Object?, Object?>;
          states.add(
            DataUse(
              metered: state['metered'] as bool?,
              saver: state['saver'] as bool?,
            ),
          );
        });
        _tell('start', orElse: () => states.add(const DataUse()));
      },
      onCancel: () {
        _channel.setMethodCallHandler(null);
        _tell('stop');
      },
    );
    return states.stream;
  }

  /// There is no phone behind the channel in a widget test, and that is fine.
  static Future<void> _tell(String what, {void Function()? orElse}) async {
    try {
      await _channel.invokeMethod<void>(what);
    } on MissingPluginException {
      orElse?.call();
    }
  }
}
