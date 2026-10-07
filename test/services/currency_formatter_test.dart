import 'package:flutter_test/flutter_test.dart';
import 'package:kcoin_merchant/services/currency_formatter.dart';

void main() {
  group('CurrencyFormatter', () {
    test('symbol maps KES to KSh prefix', () {
      expect(CurrencyFormatter.symbol('KES'), 'KSh ');
      expect(CurrencyFormatter.symbol('kes'), 'KSh ');
    });

    test('symbol maps major currencies correctly', () {
      expect(CurrencyFormatter.symbol('USD'), '\$');
      expect(CurrencyFormatter.symbol('EUR'), '€');
      expect(CurrencyFormatter.symbol('GBP'), '£');
      expect(CurrencyFormatter.symbol('CAD'), 'C\$');
      expect(CurrencyFormatter.symbol('AUD'), 'A\$');
      expect(CurrencyFormatter.symbol('JPY'), '¥');
      expect(CurrencyFormatter.symbol('CNY'), '¥');
      expect(CurrencyFormatter.symbol('INR'), '₹');
      expect(CurrencyFormatter.symbol('NGN'), '₦');
    });

    test('symbol handles unknown currencies and already formatted symbols', () {
      expect(CurrencyFormatter.symbol('AED'), 'AED ');
      expect(CurrencyFormatter.symbol('€'), '€');
      expect(CurrencyFormatter.symbol(null), '\$');
      expect(CurrencyFormatter.symbol(''), '\$');
    });

    test('format formats numbers with correct currency symbols', () {
      expect(CurrencyFormatter.format(20, 'KES'), 'KSh 20.00');
      expect(CurrencyFormatter.format(90047.93, 'KES'), 'KSh 90047.93');
      expect(CurrencyFormatter.format(0.15, 'USD'), '\$0.15');
      expect(CurrencyFormatter.format(12.5, 'EUR'), '€12.50');
      expect(CurrencyFormatter.format(null, 'USD'), '\$0.00');
    });

    test('format parses string amounts safely', () {
      expect(CurrencyFormatter.format('275.00', 'KES'), 'KSh 275.00');
      expect(CurrencyFormatter.format('invalid', 'KES'), 'KSh 0.00');
    });
  });
}
