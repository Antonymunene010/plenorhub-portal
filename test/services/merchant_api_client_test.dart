import 'package:flutter_test/flutter_test.dart';
import 'package:kcoin_merchant/services/merchant_api_client.dart';

void main() {
  group('MerchantApiClient helpers', () {
    final client = MerchantApiClient();

    test('extractList unwraps nested paginated data', () {
      final result = client.extractList({
        'data': {
          'data': [
            {'id': 1},
            {'id': 2},
          ],
        },
      });

      expect(result, hasLength(2));
      expect(result.first['id'], 1);
    });

    test('extractMap falls back to provided key', () {
      final result = client.extractMap({
        'merchant': {'id': 9, 'name': 'Shop'},
      }, fallbackKey: 'merchant');

      expect(result['id'], 9);
      expect(result['name'], 'Shop');
    });

    test('extractMap unwraps canonical data payloads without legacy fallback keys', () {
      final result = client.extractMap({
        'data': {'id': 12, 'name': 'Canonical Shop'},
      });

      expect(result['id'], 12);
      expect(result['name'], 'Canonical Shop');
    });

    test('inferContentType detects common image types', () {
      expect(client.inferContentType('logo.png'), 'image/png');
      expect(client.inferContentType('photo.jpeg'), 'image/jpeg');
      expect(client.inferContentType('document.bin'), 'application/octet-stream');
    });

    test('merchant path helpers build canonical merchant-scoped endpoints', () {
      expect(client.merchantPathFor(12), '/kmall/merchant/12');
      expect(client.merchantScopedPathFor(12, '/shipping/carriers'), '/kmall/merchant/12/shipping/carriers');
    });
  });
}
