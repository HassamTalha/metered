import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:metered/metered.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('this device answers, again and again', () async {
    for (var i = 0; i < 3; i++) {
      final use = await Metered.check().timeout(const Duration(seconds: 10));
      debugPrint('This device says: $use');
      if (kIsWeb) continue;
      if (defaultTargetPlatform
          case TargetPlatform.android ||
              TargetPlatform.iOS ||
              TargetPlatform.macOS) {
        expect(use.metered, isNotNull, reason: 'it is online');
        expect(use.saver, isNotNull);
      }
    }
  });
}
