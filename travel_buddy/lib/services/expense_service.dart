import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/expense.dart';
import 'api_config.dart';

class ExpenseService {
  static final String baseUrl = '${ApiConfig.baseUrl}/expenses';

  // GET all expenses
  static Future<List<Expense>> getExpenses() async {
    final response = await http.get(Uri.parse(baseUrl));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);

      return data
          .map((item) => Expense.fromJson(item as Map<String, dynamic>))
          .toList();
    }

    throw Exception('Failed to load expenses: ${response.body}');
  }

  // ADD new expense
  static Future<void> addExpense({
    required int tripId,
    required String title,
    required String category,
    required double amount,
    required int paidById,
    required String splitMethod,
    List<Map<String, dynamic>>? splits,
  }) async {
    final Map<String, dynamic> body = {
      'trip_id': tripId,
      'title': title,
      'category': category,
      'amount': amount,
      'paid_by': paidById,
      'split_method': splitMethod,
    };

    // Only send splits for Custom splitting.
    if (splitMethod == 'Custom') {
      body['splits'] = splits ?? [];
    }

    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (response.statusCode != 201) {
      throw Exception('Failed to add expense: ${response.body}');
    }
  }

  // UPDATE existing expense
  static Future<void> updateExpense({
    required int id,
    required int tripId,
    required String title,
    required String category,
    required double amount,
    required int paidById,
    required String splitMethod,
    List<Map<String, dynamic>>? splits,
  }) async {
    final Map<String, dynamic> body = {
      'trip_id': tripId,
      'title': title,
      'category': category,
      'amount': amount,
      'paid_by': paidById,
      'split_method': splitMethod,
    };

    // Only send splits for Custom splitting.
    if (splitMethod == 'Custom') {
      body['splits'] = splits ?? [];
    }

    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );

    if (response.statusCode != 200) {
      throw Exception('Failed to update expense: ${response.body}');
    }
  }

  // DELETE expense
  static Future<void> deleteExpense(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));

    if (response.statusCode != 200) {
      throw Exception('Failed to delete expense: ${response.body}');
    }
  }
}
