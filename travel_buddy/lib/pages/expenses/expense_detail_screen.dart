import 'package:flutter/material.dart';
import '../../models/expense.dart';
import '../../models/trip.dart';
import '../../services/auth_service.dart';
import '../../utils/money.dart';

// Pops with 'edit' or 'delete' when the user picks an action.
class ExpenseDetailScreen extends StatelessWidget {
  final Expense expense;
  final Trip trip;
  final Map<String, String> memberNames; // uid -> name

  const ExpenseDetailScreen({
    super.key,
    required this.expense,
    required this.trip,
    required this.memberNames,
  });

  IconData getCategoryIcon(String category) {
    if (category == 'Lodging') return Icons.hotel;
    if (category == 'Food') return Icons.restaurant;
    if (category == 'Transport') return Icons.flight;
    if (category == 'Activities') return Icons.confirmation_number;
    return Icons.shopping_bag;
  }

  String nameOf(String uid) => memberNames[uid] ?? 'Former member';

  @override
  Widget build(BuildContext context) {
    final uid = AuthService.currentUid;
    // Same rule as the API: the person who added it or the trip owner.
    final canChange = uid == expense.createdBy || uid == trip.createdBy;
    final foreign = expense.currency != trip.baseCurrency;
    final base = trip.baseCurrency;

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
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Expense Details',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  Text(trip.tripName, style: const TextStyle(color: Colors.grey)),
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
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        Text(expense.category, style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 20),
                        Text(
                          formatMoney(expense.amountCents, base),
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
                        ),
                        if (foreign)
                          Text(
                            'Paid ${formatMoney(expense.originalAmountCents, expense.currency)}',
                            style: const TextStyle(color: Color(0xFF6D5DF6), fontWeight: FontWeight.w600),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  detailRow('Destination', trip.destination),
                  detailRow('Date', expense.expenseDate),
                  detailRow('Paid By', nameOf(expense.paidBy)),
                  if (foreign) ...[
                    detailRow(
                      'Exchange rate',
                      '1 ${expense.currency} = ${expense.exchangeRate.toStringAsFixed(4)} $base',
                    ),
                    detailRow(
                      'Rate date',
                      expense.rateStale
                          ? '${expense.rateDate ?? '-'} (cached rate)'
                          : (expense.rateDate ?? '-'),
                    ),
                  ],
                  detailRow('Split Method', expense.splitLabel),
                  detailRow('Participants', '${expense.participants} people'),
                  const SizedBox(height: 8),
                  const Text('Shares', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  const SizedBox(height: 8),
                  ...expense.splits.entries.map(
                    (e) => detailRow(nameOf(e.key), formatMoney(e.value, base)),
                  ),
                  if (expense.notes.isNotEmpty) detailRow('Notes', expense.notes),
                  if (expense.receiptUrl != null) ...[
                    const SizedBox(height: 8),
                    const Text('Receipt', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => Scaffold(
                            backgroundColor: Colors.black,
                            appBar: AppBar(backgroundColor: Colors.black, foregroundColor: Colors.white),
                            body: Center(
                              child: InteractiveViewer(child: Image.network(expense.receiptUrl!)),
                            ),
                          ),
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          expense.receiptUrl!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (canChange) ...[
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF6D5DF6),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () => Navigator.pop(context, 'edit'),
                        child: const Text('Edit Expense', style: TextStyle(color: Colors.white)),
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
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () => _confirmDelete(context),
                        child: const Text('Delete Expense'),
                      ),
                    ),
                  ] else
                    const Text(
                      'Only the person who added this expense or the trip owner can change it.',
                      style: TextStyle(color: Colors.grey),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text('Delete "${expense.name}"? The trip total will be updated.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) Navigator.pop(context, 'delete');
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
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
