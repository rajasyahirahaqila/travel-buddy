import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/expense.dart';
import 'api_client.dart';

// Result of an add/edit/delete: the trip's new totals and whether this
// change created a budget alert ("budget_80" or "budget_100").
class BudgetResult {
  final int budgetCents;
  final int totalSpentCents;
  final double percentUsed;
  final String? alertCreated;

  BudgetResult({
    required this.budgetCents,
    required this.totalSpentCents,
    required this.percentUsed,
    this.alertCreated,
  });

  factory BudgetResult.fromJson(Map<String, dynamic> json) => BudgetResult(
        budgetCents: (json['budgetCents'] as num?)?.toInt() ?? 0,
        totalSpentCents: (json['totalSpentCents'] as num?)?.toInt() ?? 0,
        percentUsed: (json['percentUsed'] as num?)?.toDouble() ?? 0,
        alertCreated: json['alertCreated'] as String?,
      );
}

// Expenses are read live from Firestore. All writes go through the Travel
// Buddy API, which converts the currency, splits the amount, updates the
// budget and writes alerts in one transaction (the security rules block
// the app from writing expenses directly).
class ExpenseService {
  static Stream<List<Expense>> streamExpenses(String tripId) {
    return FirebaseFirestore.instance
        .collection('trips')
        .doc(tripId)
        .collection('expenses')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Expense.fromFirestore(tripId, d)).toList());
  }

  // Request body for POST/PUT (spec 6.3). Amounts are integer cents.
  static Map<String, dynamic> body({
    required String name,
    required String category,
    String? notes,
    required String currency,
    required int originalAmountCents,
    required String paidBy,
    required String splitType,
    List<String>? selectedMembers,
    Map<String, int>? customSplits,
    String? receiptUrl,
    String? expenseDate,
  }) =>
      {
        'name': name,
        'category': category,
        'notes': ?notes,
        'currency': currency,
        'originalAmountCents': originalAmountCents,
        'paidBy': paidBy,
        'splitType': splitType,
        if (splitType == 'selected') 'selectedMembers': selectedMembers,
        if (splitType == 'custom') 'customSplits': customSplits,
        'receiptUrl': ?receiptUrl,
        'expenseDate': ?expenseDate,
      };

  static Future<BudgetResult> addExpense(String tripId, Map<String, dynamic> body) async {
    final res = await ApiClient.post('/api/trips/$tripId/expenses', body);
    return BudgetResult.fromJson(res['budget'] as Map<String, dynamic>);
  }

  static Future<BudgetResult> updateExpense(
    String tripId,
    String expenseId,
    Map<String, dynamic> body,
  ) async {
    final res = await ApiClient.put('/api/trips/$tripId/expenses/$expenseId', body);
    return BudgetResult.fromJson(res['budget'] as Map<String, dynamic>);
  }

  static Future<BudgetResult> deleteExpense(String tripId, String expenseId) async {
    final res = await ApiClient.delete('/api/trips/$tripId/expenses/$expenseId');
    return BudgetResult.fromJson(res['budget'] as Map<String, dynamic>);
  }
}
