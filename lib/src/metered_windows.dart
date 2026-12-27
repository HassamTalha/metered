import 'dart:async';
import 'dart:ffi';

import 'package:ffi/ffi.dart';

import 'data_use.dart';
import 'metered_platform.dart';

/// Windows 10 version 2004 and newer. Older versions do not tell anything.
class MeteredWindows extends MeteredPlatform {
  const MeteredWindows();

  static void registerWith() =>
      MeteredPlatform.instance = const MeteredWindows();

  @override
  Stream<DataUse> get changes {
    final _Windows windows;
    try {
      windows = _Windows();
    } on ArgumentError {
      return Stream.value(const DataUse());
    }

    late final StreamController<DataUse> states;
    late final NativeCallable<_OnChange> onChange;
    final watch = calloc<Pointer<Void>>();
    states = StreamController(
      onListen: () {
        // Windows calls from a thread of its own. The details that it brings
        // are gone by the time we are back on ours, so ask again.
        onChange = NativeCallable.listener((Pointer<Void> _, int _) {
          if (!states.isClosed) states.add(windows.read());
        });
        windows.notify(onChange.nativeFunction, nullptr, 0, watch);
        states.add(windows.read());
      },
      onCancel: () {
        if (watch.value != nullptr) windows.cancel(watch.value);
        onChange.close();
        calloc.free(watch);
      },
    );
    return states.stream;
  }
}

typedef _OnChange = Void Function(Pointer<Void> context, IntPtr hint);

// NL_NETWORK_CONNECTIVITY_HINT in nldef.h.
final class _Hint extends Struct {
  @Int32()
  external int level;
  @Int32()
  external int cost;
  @Uint8()
  external int approachingDataLimit;
  @Uint8()
  external int overDataLimit;
  @Uint8()
  external int roaming;
}

/// The part of iphlpapi.dll that we need, from netioapi.h.
class _Windows {
  static final _library = DynamicLibrary.open('iphlpapi.dll');

  final _get = _library
      .lookupFunction<
        Uint32 Function(Pointer<_Hint>),
        int Function(Pointer<_Hint>)
      >('GetNetworkConnectivityHint');

  final notify = _library
      .lookupFunction<
        Uint32 Function(
          Pointer<NativeFunction<_OnChange>>,
          Pointer<Void>,
          Uint8,
          Pointer<Pointer<Void>>,
        ),
        int Function(
          Pointer<NativeFunction<_OnChange>>,
          Pointer<Void>,
          int,
          Pointer<Pointer<Void>>,
        )
      >('NotifyNetworkConnectivityHintChange');

  final cancel = _library
      .lookupFunction<
        Uint32 Function(Pointer<Void>),
        int Function(Pointer<Void>)
      >('CancelMibChangeNotify2');

  DataUse read() => using((arena) {
    final hint = arena<_Hint>();
    if (_get(hint) != 0) return const DataUse();
    return DataUse(
      metered: switch (hint.ref.cost) {
        1 => false, // Unrestricted
        2 || 3 => true, // Fixed: a limit. Variable: paid by use.
        _ => null,
      },
    );
  });
}
