import 'dart:async';

import 'data_use.dart';
import 'metered_platform.dart';

/// Tells whether the internet connection costs money, or is limited.
abstract final class Metered {
  /// Looks at the connection once.
  static Future<DataUse> check() => changes.first;

  /// The connection now, and again each time that it changes.
  ///
  /// Everybody who listens gets the present state first. The device is only
  /// watched while somebody listens.
  static final Stream<DataUse> changes = Stream.multi((listener) {
    _listeners.add(listener);
    if (_last case final last?) listener.add(last);
    _source ??= MeteredPlatform.instance.changes.listen((use) {
      if (use == _last) return;
      _last = use;
      for (final listener in _listeners.toList()) {
        listener.add(use);
      }
    });
    listener.onCancel = () {
      _listeners.remove(listener);
      if (_listeners.isNotEmpty) return;
      _source?.cancel();
      _source = null;
      _last = null;
    };
  }, isBroadcast: true);

  static final _listeners = <MultiStreamController<DataUse>>{};
  static StreamSubscription<DataUse>? _source;
  static DataUse? _last;
}
