import 'package:cloud_firestore/cloud_firestore.dart';

// trips/{tripId}/expenses/{expenseId}. Written only by the Travel Buddy API.
// amountCents is in the trip's base currency; originalAmountCents is in
// [currency] (every currency stored as amount x 100).
class Expense {
  final String id;
  final String tripId;
  final String name;
  final String category;
  final String notes;
  final String paidBy; // UID
  final String currency;
  final int originalAmountCents;
  final double exchangeRate; // 1 [currency] = exchangeRate base currency
  final String? rateDate;
  final bool rateStale;
  final int amountCents;
  final String splitType; // 'equal' | 'selected' | 'custom'
  final Map<String, int> splits; // uid -> cents, sums to amountCents
  final String? receiptUrl;
  final String expenseDate;
  final String createdBy;
  final DateTime? createdAt;

  Expense({
    required this.id,
    required this.tripId,
    required this.name,
    required this.category,
    this.notes = '',
    required this.paidBy,
    required this.currency,
    required this.originalAmountCents,
    this.exchangeRate = 1,
    this.rateDate,
    this.rateStale = false,
    required this.amountCents,
    required this.splitType,
    required this.splits,
    this.receiptUrl,
    required this.expenseDate,
    required this.createdBy,
    this.createdAt,
  });

  factory Expense.fromFirestore(String tripId, DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final rawSplits = (d['splits'] as Map?) ?? const {};
    final receipt = d['receiptUrl'] as String?;
    return Expense(
      id: doc.id,
      tripId: tripId,
      name: d['name'] ?? '',
      category: d['category'] ?? 'Other',
      notes: d['notes'] ?? '',
      paidBy: d['paidBy'] ?? '',
      currency: d['currency'] ?? 'MYR',
      originalAmountCents: (d['originalAmountCents'] as num?)?.toInt() ?? 0,
      exchangeRate: (d['exchangeRate'] as num?)?.toDouble() ?? 1,
      rateDate: d['rateDate'],
      rateStale: d['rateStale'] == true,
      amountCents: (d['amountCents'] as num?)?.toInt() ?? 0,
      splitType: d['splitType'] ?? 'equal',
      splits: rawSplits.map((k, v) => MapEntry('$k', (v as num).toInt())),
      receiptUrl: receipt != null && receipt.isNotEmpty ? receipt : null,
      expenseDate: d['expenseDate'] ?? '',
      createdBy: d['createdBy'] ?? '',
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  int get participants => splits.length;

  // Label used by the existing screens: 'Equal', 'Selected' or 'Custom'.
  String get splitLabel => switch (splitType) {
        'selected' => 'Selected',
        'custom' => 'Custom',
        _ => 'Equal',
      };
}
