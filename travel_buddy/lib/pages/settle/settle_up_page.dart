import 'package:flutter/material.dart';
import '../../services/settlement_service.dart';
import '../../utils/money.dart';

// Who owes whom, from the Travel Buddy API. Pull down to refresh.
class SettleUpPage extends StatefulWidget {
  final String tripId;
  final String tripName;

  const SettleUpPage({super.key, required this.tripId, required this.tripName});

  @override
  State<SettleUpPage> createState() => _SettleUpPageState();
}

class _SettleUpPageState extends State<SettleUpPage> {
  Settlement? _settlement;
  String? _error;
  bool _loading = true;

  static const _green = Color(0xFF22C58B);
  static const _red = Color(0xFFE5484D);
  static const _purple = Color(0xFF5B5BD6);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = _settlement == null;
      _error = null;
    });
    try {
      final result = await SettlementService.getSettlement(widget.tripId);
      if (!mounted) return;
      setState(() {
        _settlement = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settle Up'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: _loading
          // The first request can take a while if the server was asleep.
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Calculating balances…', style: TextStyle(color: Colors.grey)),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: _error != null ? _buildError() : _buildContent(_settlement!),
              ),
            ),
    );
  }

  List<Widget> _buildError() => [
        const SizedBox(height: 80),
        const Icon(Icons.cloud_off, size: 48, color: Colors.grey),
        const SizedBox(height: 12),
        Text(_error!, textAlign: TextAlign.center),
        const SizedBox(height: 8),
        const Text('Pull down to try again.', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
      ];

  List<Widget> _buildContent(Settlement s) {
    final currency = s.baseCurrency;
    return [
      Text(widget.tripName, style: const TextStyle(color: Colors.grey)),
      const SizedBox(height: 16),
      _sectionTitle('Balances', Icons.account_balance_wallet_outlined),
      const SizedBox(height: 10),
      ...s.balances.map((b) => _balanceTile(b, currency)),
      const SizedBox(height: 24),
      _sectionTitle('Payments to settle', Icons.swap_horiz),
      const SizedBox(height: 10),
      if (s.payments.isEmpty)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
          child: const Row(
            children: [
              Icon(Icons.check_circle, color: _green),
              SizedBox(width: 10),
              Expanded(child: Text('Everyone is settled up.')),
            ],
          ),
        )
      else
        ...s.payments.map((p) => _paymentTile(p, currency)),
      const SizedBox(height: 12),
      if (s.payments.isNotEmpty)
        Text(
          '${s.payments.length} payment${s.payments.length == 1 ? '' : 's'} settle the whole trip.',
          style: const TextStyle(color: Colors.grey),
        ),
    ];
  }

  Widget _sectionTitle(String title, IconData icon) => Row(
        children: [
          Icon(icon, size: 18, color: _purple),
          const SizedBox(width: 6),
          Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      );

  Widget _balanceTile(MemberBalance b, String currency) {
    final receives = b.balanceCents > 0;
    final owes = b.balanceCents < 0;
    final color = receives ? _green : (owes ? _red : Colors.grey);
    final label = receives ? 'gets back' : (owes ? 'owes' : 'settled');

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: color.withValues(alpha: 0.15),
            child: Text(
              b.name.isNotEmpty ? b.name[0].toUpperCase() : '?',
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  'Paid ${formatMoney(b.paidCents, currency)} · Share ${formatMoney(b.shareCents, currency)}',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${receives ? '+' : (owes ? '−' : '')}${formatMoney(b.balanceCents.abs(), currency)}',
                style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15),
              ),
              Text(label, style: TextStyle(color: color, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _paymentTile(Payment p, String currency) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEDE9FE)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: const Color(0xFFEDE9FE), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.arrow_forward, color: _purple),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: p.fromName, style: const TextStyle(fontWeight: FontWeight.bold, color: _red)),
                  const TextSpan(text: ' pays '),
                  TextSpan(text: p.toName, style: const TextStyle(fontWeight: FontWeight.bold, color: _green)),
                ],
              ),
            ),
          ),
          Text(
            formatMoney(p.amountCents, currency),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),
        ],
      ),
    );
  }
}
