import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api_config.dart';

class ExpenseService {
  static final String baseUrl = '${ApiConfig.baseUrl}/expenses';

  static Future<List<dynamic>> getExpenses() async {
    final response = await http.get(Uri.parse(baseUrl));

    print('GET STATUS: ${response.statusCode}');
    print('GET BODY: ${response.body}');

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception('Failed to load expenses: ${response.body}');
  }

  static Future<void> addExpense({
    required String title,
    required String category,
    required double amount,
    required String paidBy,
    required String splitMethod,
    required int participants,
    required String country,
    required String tripName,
  }) async {
    final response = await http.post(
      Uri.parse(baseUrl),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "title": title,
        "category": category,
        "amount": amount,
        "paid_by": paidBy,
        "split_method": splitMethod,
        "participants": participants,
        "country": country,
        "trip_name": tripName,
      }),
    );

    print('ADD STATUS: ${response.statusCode}');
    print('ADD BODY: ${response.body}');

    if (response.statusCode != 201) {
      throw Exception('Failed to add expense: ${response.body}');
    }
  }

  static Future<void> updateExpense({
    required int id,
    required String title,
    required String category,
    required double amount,
    required String paidBy,
    required String splitMethod,
    required int participants,
    required String country,
    required String tripName,
  }) async {
    final response = await http.put(
      Uri.parse('$baseUrl/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        "title": title,
        "category": category,
        "amount": amount,
        "paid_by": paidBy,
        "split_method": splitMethod,
        "participants": participants,
        "country": country,
        "trip_name": tripName,
      }),
    );

    print('UPDATE STATUS: ${response.statusCode}');
    print('UPDATE BODY: ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('Failed to update expense: ${response.body}');
    }
  }

  static Future<void> deleteExpense(int id) async {
    final response = await http.delete(Uri.parse('$baseUrl/$id'));

    print('DELETE STATUS: ${response.statusCode}');
    print('DELETE BODY: ${response.body}');

    if (response.statusCode != 200) {
      throw Exception('Failed to delete expense: ${response.body}');
    }
  }
}