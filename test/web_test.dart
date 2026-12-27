@TestOn('browser')
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:metered/src/metered_web.dart';

void main() {
  test('asks the real browser', () async {
    final use = await const MeteredWeb().changes.first;
    expect(use.saver, isFalse, reason: 'Chrome says so by default');
  });
}
