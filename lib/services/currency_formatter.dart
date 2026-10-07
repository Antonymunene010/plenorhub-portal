class CurrencyFormatter {
  CurrencyFormatter._();

  /// Return display symbol or prefix for a currency code.
  static String symbol(String? code) {
    if (code == null) return '\$';
    final trimmed = code.trim();
    if (trimmed.isEmpty) return '\$';

    switch (trimmed.toUpperCase()) {
      case 'USD':
      case '\$':
        return '\$';
      case 'EUR':
      case '€':
        return '€';
      case 'GBP':
      case '£':
        return '£';
      case 'KES':
      case 'KSH':
        return 'KSh ';
      case 'UGX':
        return 'USh ';
      case 'TZS':
        return 'TSh ';
      case 'RWF':
        return 'RF ';
      case 'NGN':
      case '₦':
        return '₦';
      case 'GHS':
      case 'GH₵':
        return 'GH₵ ';
      case 'ZAR':
        return 'R ';
      case 'CAD':
        return 'C\$';
      case 'AUD':
        return 'A\$';
      case 'SGD':
        return 'S\$';
      case 'JPY':
      case 'CNY':
      case 'RMB':
      case '¥':
        return '¥';
      case 'KRW':
      case '₩':
        return '₩';
      case 'INR':
      case '₹':
        return '₹';
      case 'MYR':
        return 'RM ';
      case 'THB':
      case '฿':
        return '฿';
      case 'BRL':
        return 'R\$';
      case 'CHF':
        return 'CHF ';
      default:
        if (trimmed.length == 1 && !RegExp(r'[a-zA-Z0-9]').hasMatch(trimmed)) {
          return trimmed;
        }
        return '$trimmed ';
    }
  }

  /// Format an amount with its currency symbol.
  static String format(dynamic amount, [String? currencyCode]) {
    final numVal = amount is num
        ? amount
        : (amount != null ? double.tryParse(amount.toString()) : null) ?? 0.0;
    final sym = symbol(currencyCode);
    return '$sym${numVal.toStringAsFixed(2)}';
  }
}
