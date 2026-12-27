import 'dart:async';

import 'package:flutter/widgets.dart';

import 'data_use.dart';
import 'metered.dart';

/// Builds again each time that the cost of the connection changes.
///
/// ```dart
/// MeteredBuilder(
///   builder: (context, use, child) =>
///       use.shouldSave ? const PlayButton() : const AutoplayVideo(),
/// )
/// ```
class MeteredBuilder extends StatefulWidget {
  const MeteredBuilder({
    super.key,
    required this.builder,
    this.initial = const DataUse(),
    this.child,
  });

  /// Gets [initial] for a moment, until the device has answered.
  final Widget Function(BuildContext context, DataUse use, Widget? child)
  builder;

  /// What to show before the first answer. Nothing is known by default.
  final DataUse initial;

  /// A part that does not depend on the connection, and need not be built again.
  final Widget? child;

  @override
  State<MeteredBuilder> createState() => _MeteredBuilderState();
}

class _MeteredBuilderState extends State<MeteredBuilder> {
  late DataUse _use = widget.initial;
  late final StreamSubscription<DataUse> _changes;

  @override
  void initState() {
    super.initState();
    _changes = Metered.changes.listen((use) => setState(() => _use = use));
  }

  @override
  void dispose() {
    _changes.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, _use, widget.child);
}
