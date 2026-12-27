import 'package:flutter/foundation.dart';

/// What we know about the connection that the device uses now.
@immutable
class DataUse {
  const DataUse({this.metered, this.saver});

  /// Whether the connection has a price or a limit, such as mobile data or a
  /// phone's hotspot.
  ///
  /// Null when the device is offline, or when the platform cannot tell.
  final bool? metered;

  /// Whether the person asked for less data, with Data Saver or Low Data Mode.
  ///
  /// Null when the platform has no such setting.
  final bool? saver;

  /// Whether to hold back: no big downloads, no video that starts by itself.
  ///
  /// False when nothing is known, so an unknown connection works as usual.
  bool get shouldSave => (metered ?? false) || (saver ?? false);

  @override
  bool operator ==(Object other) =>
      other is DataUse && other.metered == metered && other.saver == saver;

  @override
  int get hashCode => Object.hash(metered, saver);

  @override
  String toString() => 'DataUse(metered: $metered, saver: $saver)';
}
