// Money is stored as integer cents (sen) everywhere and only turned into
// "RM 1,800.00" for display (ITT632 spec, section 5 "Money rule").

// Currencies the Frankfurter API supports (ECB reference rates).
const List<String> kSupportedCurrencies = [
  'MYR', 'AUD', 'BGN', 'BRL', 'CAD', 'CHF', 'CNY', 'CZK', 'DKK', 'EUR',
  'GBP', 'HKD', 'HUF', 'IDR', 'ILS', 'INR', 'ISK', 'JPY', 'KRW', 'MXN',
  'NOK', 'NZD', 'PHP', 'PLN', 'RON', 'SEK', 'SGD', 'THB', 'TRY', 'USD',
  'ZAR',
];

// "RM" for Malaysian ringgit, the ISO code for everything else.
String currencyLabel(String code) => code == 'MYR' ? 'RM' : code;

String _groupThousands(int whole) =>
    whole.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',');

// 180000 -> "1,800.00"; with decimals: false -> "1,800".
String formatCentsPlain(int cents, {bool decimals = true}) {
  final negative = cents < 0;
  final abs = cents.abs();
  if (!decimals) {
    final rounded = (abs / 100).round();
    return '${negative ? '-' : ''}${_groupThousands(rounded)}';
  }
  final whole = abs ~/ 100;
  final frac = (abs % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}${_groupThousands(whole)}.$frac';
}

// ("MYR", 180000) -> "RM 1,800.00".
String formatMoney(int cents, String currency, {bool decimals = true}) =>
    '${currencyLabel(currency)} ${formatCentsPlain(cents, decimals: decimals)}';

// "1800.5" -> 180050. Returns null for empty or invalid input.
// Every currency is stored as amount x 100, even JPY (spec 7.5 note).
int? parseToCents(String input) {
  final text = input.trim().replaceAll(',', '');
  if (text.isEmpty) return null;
  final value = double.tryParse(text);
  if (value == null || value.isNaN || value.isInfinite) return null;
  return (value * 100).round();
}

// 180050 -> "1800.50" for pre-filling text fields.
String centsToInput(int cents) => (cents / 100).toStringAsFixed(2);
