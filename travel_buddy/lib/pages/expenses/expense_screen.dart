import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../models/member.dart';
import '../../models/trip.dart';
import '../../services/api_client.dart';
import '../../services/expense_service.dart';
import '../../services/member_service.dart';
import '../../services/trip_service.dart';
import '../../utils/money.dart';
import 'add_edit_expense_screen.dart';
import 'expense_detail_screen.dart';

// Wallet: budget summary and live expense list for one trip at a time.
class ExpenseScreen extends StatefulWidget {
  // Trip to show first (when opened from a trip page).
  final String? initialTripId;

  const ExpenseScreen({super.key, this.initialTripId});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  late final Stream<List<Trip>> _tripsStream = TripService.streamMyTrips();

  // One live stream per trip, created once and reused across rebuilds.
  final Map<String, Stream<List<Expense>>> _expenseStreams = {};
  final Map<String, Stream<List<Member>>> _memberStreams = {};

  List<Trip> trips = [];
  String? selectedTripId;

  Trip? get selectedTrip {
    for (final t in trips) {
      if (t.id == selectedTripId) return t;
    }
    return null;
  }

  Stream<List<Expense>> _expensesFor(String tripId) =>
      _expenseStreams.putIfAbsent(tripId, () => ExpenseService.streamExpenses(tripId));

  Stream<List<Member>> _membersFor(String tripId) =>
      _memberStreams.putIfAbsent(tripId, () => MemberService.streamMembers(tripId));

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  // Shows the budget alert returned by the API, if this change created one.
  void showBudgetResult(BudgetResult result, String doneMessage) {
    final trip = selectedTrip;
    if (result.alertCreated == null || trip == null) {
      showMessage(doneMessage);
      return;
    }
    final over = result.alertCreated == 'budget_100';
    final text = over
        ? '${trip.name} is over budget: '
            '${formatMoney(result.totalSpentCents, trip.baseCurrency)} of '
            '${formatMoney(result.budgetCents, trip.baseCurrency)}'
        : '${trip.name}: ${result.percentUsed.round()}% of the budget has been used';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: over ? Colors.red.shade700 : const Color(0xFFB8860B),
        content: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(child: Text(text)),
          ],
        ),
        duration: const Duration(seconds: 5),
      ),
    );
  }

  Future<void> openAddExpenseScreen() async {
    final trip = selectedTrip;
    if (trip == null) return;

    final result = await Navigator.push<BudgetResult>(
      context,
      MaterialPageRoute(builder: (_) => AddEditExpenseScreen(defaultTripId: trip.id)),
    );
    if (!mounted || result == null) return;
    showBudgetResult(result, 'Expense added successfully.');
  }

  Future<void> openExpenseDetails(Expense expense, Map<String, String> names) async {
    final trip = selectedTrip;
    if (trip == null) return;

    final action = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => ExpenseDetailScreen(expense: expense, trip: trip, memberNames: names),
      ),
    );
    if (!mounted) return;

    if (action == 'edit') {
      final result = await Navigator.push<BudgetResult>(
        context,
        MaterialPageRoute(builder: (_) => AddEditExpenseScreen(expense: expense)),
      );
      if (!mounted || result == null) return;
      showBudgetResult(result, 'Expense updated successfully.');
    }

    if (action == 'delete') {
      try {
        await ExpenseService.deleteExpense(expense.tripId, expense.id);
        showMessage('Expense deleted successfully.');
      } on ApiException catch (e) {
        showMessage(e.message);
      } catch (e) {
        showMessage('Failed to delete expense: $e');
      }
    }
  }

  IconData getCategoryIcon(String category) {
    if (category == 'Lodging') return Icons.hotel;
    if (category == 'Food') return Icons.restaurant;
    if (category == 'Transport') return Icons.flight;
    if (category == 'Activities') return Icons.confirmation_number;
    return Icons.shopping_bag;
  }

  Color getCategoryColor(String category) {
    if (category == 'Lodging') return Colors.blue;
    if (category == 'Food') return Colors.orange;
    if (category == 'Transport') return Colors.green;
    if (category == 'Activities') return Colors.purple;
    return Colors.pink;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Trip>>(
      stream: _tripsStream,
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          trips = snapshot.data!;
          if (selectedTrip == null && trips.isNotEmpty) {
            selectedTripId = trips.any((t) => t.id == widget.initialTripId)
                ? widget.initialTripId
                : trips.first.id;
          }
        }

        return Scaffold(
          // Opened from a trip page: show a back button.
          appBar: widget.initialTripId == null
              ? null
              : AppBar(
                  backgroundColor: const Color(0xFFF7F9FC),
                  foregroundColor: Colors.black,
                  elevation: 0,
                ),
          body: SafeArea(
            child: snapshot.hasError
                ? Center(child: Text('Failed to load trips: ${snapshot.error}'))
                : !snapshot.hasData
                    ? const Center(child: CircularProgressIndicator())
                    : trips.isEmpty
                        ? const Center(child: Text('No trips found.'))
                        : buildExpensePage(selectedTrip!),
          ),
          floatingActionButton: trips.isEmpty
              ? null
              : FloatingActionButton.extended(
                  backgroundColor: const Color(0xFF6D5DF6),
                  onPressed: openAddExpenseScreen,
                  icon: const Icon(Icons.add, color: Colors.white),
                  label: const Text('Add Expense', style: TextStyle(color: Colors.white)),
                ),
        );
      },
    );
  }

  Widget buildExpensePage(Trip trip) {
    return StreamBuilder<List<Member>>(
      stream: _membersFor(trip.id),
      builder: (context, memberSnap) {
        final names = {for (final m in memberSnap.data ?? const <Member>[]) m.id: m.name};
        return StreamBuilder<List<Expense>>(
          stream: _expensesFor(trip.id),
          builder: (context, expenseSnap) {
            final expenses = expenseSnap.data ?? const <Expense>[];
            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Expenses',
                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      buildTripDropdown(),
                      const SizedBox(height: 18),
                      buildBudgetCard(trip),
                      const SizedBox(height: 22),
                      Row(
                        children: [
                          Expanded(
                            child: summaryBox(
                              'Spent',
                              formatMoney(trip.totalSpentCents, trip.baseCurrency, decimals: false),
                              Icons.payments,
                              const Color(0xFFEFF6FF),
                              const Color(0xFF2563EB),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: summaryBox(
                              'Total Budget',
                              formatMoney(trip.budgetCents, trip.baseCurrency, decimals: false),
                              Icons.account_balance_wallet,
                              const Color(0xFFE8FFF4),
                              const Color(0xFF10B981),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Recent Expenses',
                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${expenses.length} total',
                            style: const TextStyle(color: Color(0xFF6D5DF6)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (expenseSnap.hasError)
                        Padding(
                          padding: const EdgeInsets.all(30),
                          child: Text('Failed to load expenses: ${expenseSnap.error}'),
                        )
                      else if (!expenseSnap.hasData)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (expenses.isEmpty)
                        const Padding(
                          padding: EdgeInsets.all(30),
                          child: Center(
                            child: Text(
                              'No expenses for this trip yet',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        ),
                      ...expenses.map(
                        (expense) => GestureDetector(
                          onTap: () => openExpenseDetails(expense, names),
                          child: expenseCard(expense, trip, names),
                        ),
                      ),
                      const SizedBox(height: 80),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget buildTripDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: selectedTripId,
          isExpanded: true,
          items: trips
              .map((trip) => DropdownMenuItem<String>(
                    value: trip.id,
                    child: Text('${trip.destination} - ${trip.tripName}'),
                  ))
              .toList(),
          onChanged: (tripId) {
            if (tripId != null) setState(() => selectedTripId = tripId);
          },
        ),
      ),
    );
  }

  Widget buildBudgetCard(Trip trip) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF667EEA),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.tripName,
                  style: const TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(trip.destination, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 18),
                Text(
                  '${formatMoney(trip.remainingCents, trip.baseCurrency, decimals: false)} left',
                  style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const Text('remaining budget', style: TextStyle(color: Colors.white70)),
              ],
            ),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 95,
                height: 95,
                child: CircularProgressIndicator(
                  // totalSpentCents / budgetCents, calculated on the device.
                  value: trip.usedFraction.clamp(0.0, 1.0),
                  strokeWidth: 12,
                  backgroundColor: Colors.white24,
                  color: trip.usedFraction >= 1 ? Colors.redAccent : Colors.white,
                ),
              ),
              Text(
                '${trip.usedPercent}%',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget summaryBox(String title, String value, IconData icon, Color bgColor, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(color: Colors.grey)),
          Text(value, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget expenseCard(Expense expense, Trip trip, Map<String, String> names) {
    final payer = names[expense.paidBy] ?? 'Former member';
    final String splitText;
    switch (expense.splitType) {
      case 'custom':
        splitText = 'Custom split';
        break;
      case 'selected':
        splitText = 'Split by ${expense.participants}';
        break;
      default:
        final perPerson = expense.participants > 0 ? expense.amountCents ~/ expense.participants : 0;
        splitText = '${formatMoney(perPerson, trip.baseCurrency)}/person';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: getCategoryColor(expense.category).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(getCategoryIcon(expense.category), color: getCategoryColor(expense.category)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(expense.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  '${trip.destination} • $payer paid',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                formatMoney(expense.amountCents, trip.baseCurrency),
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              // The original amount when it was paid in another currency.
              if (expense.currency != trip.baseCurrency)
                Text(
                  formatMoney(expense.originalAmountCents, expense.currency, decimals: false),
                  style: const TextStyle(color: Color(0xFF6D5DF6), fontSize: 12),
                ),
              Text(splitText, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            ],
          ),
        ],
      ),
    );
  }
}
