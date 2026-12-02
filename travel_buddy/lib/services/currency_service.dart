import 'api_client.dart';

// An exchange rate from the Travel Buddy API (which gets it from Frankfurter
// and caches it): 1 [from] = [rate] [to].
class RateInfo {
  final String from;
  final String to;
  final String date; // the rate's date; weekends use the previous working day
  final double rate;
  final bool stale; // true if Frankfurter was down and a cached rate was used

  RateInfo({
    required this.from,
    required this.to,
    required this.date,
    required this.rate,
    required this.stale,
  });
}

class CurrencyService {
  // GET /api/currency/rate, used to preview the converted amount.
  static Future<RateInfo> getRate({
    required String from,
    required String to,
    String? date,
  }) async {
    final json = await ApiClient.get('/api/currency/rate', query: {
      'from': from,
      'to': to,
      'date': ?date,
    });
    return RateInfo(
      from: json['from'] as String? ?? from,
      to: json['to'] as String? ?? to,
      date: json['date'] as String? ?? '',
      rate: (json['rate'] as num).toDouble(),
      stale: json['stale'] == true,
    );
  }
}
