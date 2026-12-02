import 'api_client.dart';

class MemberBalance {
  final String uid;
  final String name;
  final int paidCents;
  final int shareCents;
  final int balanceCents; // > 0 receives money, < 0 owes money

  MemberBalance.fromJson(Map<String, dynamic> j)
      : uid = j['uid'] as String,
        name = j['name'] as String? ?? 'Member',
        paidCents = (j['paidCents'] as num).toInt(),
        shareCents = (j['shareCents'] as num).toInt(),
        balanceCents = (j['balanceCents'] as num).toInt();
}

class Payment {
  final String from;
  final String fromName;
  final String to;
  final String toName;
  final int amountCents;

  Payment.fromJson(Map<String, dynamic> j)
      : from = j['from'] as String,
        fromName = j['fromName'] as String? ?? 'Member',
        to = j['to'] as String,
        toName = j['toName'] as String? ?? 'Member',
        amountCents = (j['amountCents'] as num).toInt();
}

class Settlement {
  final String baseCurrency;
  final List<MemberBalance> balances;
  final List<Payment> payments;

  Settlement.fromJson(Map<String, dynamic> j)
      : baseCurrency = j['baseCurrency'] as String? ?? 'MYR',
        balances = (j['balances'] as List? ?? const [])
            .map((b) => MemberBalance.fromJson(b as Map<String, dynamic>))
            .toList(),
        payments = (j['payments'] as List? ?? const [])
            .map((p) => Payment.fromJson(p as Map<String, dynamic>))
            .toList();
}

class SettlementService {
  // GET /api/trips/:tripId/settlement: each member's balance and the fewest
  // payments that settle the trip, calculated by the Travel Buddy API.
  static Future<Settlement> getSettlement(String tripId) async =>
      Settlement.fromJson(await ApiClient.get('/api/trips/$tripId/settlement'));
}
