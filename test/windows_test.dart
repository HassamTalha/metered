@TestOn('windows')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:metered/src/metered_windows.dart';

void main() {
  test('asks the real Windows, more than once', () async {
    for (var i = 0; i < 3; i++) {
      final use = await const MeteredWindows().changes.first;
      expect(use.metered, isNotNull, reason: 'this computer is online');
    }
  });
}
