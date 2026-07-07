import 'package:flutter/material.dart';
import '../../models/expense.dart';

class ExpenseDetailScreen extends StatelessWidget {
  final Expense expense;

  const ExpenseDetailScreen({super.key, required this.expense});

  IconData getCategoryIcon(String category) {
    if (category == 'Lodging') {
      return Icons.hotel;
    }

    if (category == 'Food') {
      return Icons.restaurant;
    }

    if (category == 'Transport') {
      return Icons.flight;
    }

    if (category == 'Activities') {
      return Icons.confirmation_number;
    }

    return Icons.shopping_bag;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.arrow_back_ios_new),
                  ),

                  const SizedBox(height: 10),

                  const Text(
                    'Expense Details',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),

                  Text(
                    expense.tripName,
                    style: const TextStyle(color: Colors.grey),
                  ),

                  const SizedBox(height: 24),

                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 36,
                          backgroundColor: const Color(0xFFEFF6FF),
                          child: Icon(
                            getCategoryIcon(expense.category),
                            color: const Color(0xFF2563EB),
                            size: 34,
                          ),
                        ),

                        const SizedBox(height: 16),

                        Text(
                          expense.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        Text(
                          expense.category,
                          style: const TextStyle(color: Colors.grey),
                        ),

                        const SizedBox(height: 20),

                        Text(
                          'RM ${expense.amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  detailRow('Country', expense.country),

                  detailRow('Trip', expense.tripName),

                  detailRow('Paid By', expense.paidBy),

                  detailRow('Split Method', expense.splitMethod),

                  detailRow('Participants', '${expense.participants} people'),

                  detailRow(
                    'Each Person',
                    'RM ${expense.perPerson.toStringAsFixed(2)}',
                  ),

                  const SizedBox(height: 24),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6D5DF6),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context, 'edit');
                      },
                      child: const Text(
                        'Edit Expense',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.redAccent,
                        side: const BorderSide(color: Colors.redAccent),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () {
                        Navigator.pop(context, 'delete');
                      },
                      child: const Text('Delete Expense'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget detailRow(String title, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Text(title, style: const TextStyle(color: Colors.grey)),

          const Spacer(),

          Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}
