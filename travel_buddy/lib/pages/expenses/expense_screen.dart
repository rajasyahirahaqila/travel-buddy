import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../models/trip.dart';
import '../../services/expense_service.dart';
import '../../services/trip_service.dart';
import 'add_edit_expense_screen.dart';
import 'expense_detail_screen.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  List<Expense> expenses = [];
  List<Trip> trips = [];

  Trip? selectedTrip;

  bool isLoading = true;

  List<Expense> get filteredExpenses {
    if (selectedTrip == null) {
      return [];
    }

    return expenses
        .where((expense) => expense.tripId == selectedTrip!.id)
        .toList();
  }

  double get totalBudget {
    return selectedTrip?.budget ?? 0;
  }

  double get totalSpent {
    return filteredExpenses.fold(0, (sum, expense) => sum + expense.amount);
  }

  double get remainingBudget {
    return totalBudget - totalSpent;
  }

  int get budgetUsed {
    if (totalBudget <= 0) {
      return 0;
    }

    return ((totalSpent / totalBudget) * 100).round();
  }

  double get budgetProgress {
    if (totalBudget <= 0) {
      return 0;
    }

    final progress = totalSpent / totalBudget;

    return progress.clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final loadedTrips = await TripService.getTrips();
      final loadedExpenses = await ExpenseService.getExpenses();

      if (!mounted) {
        return;
      }

      setState(() {
        trips = loadedTrips;
        expenses = loadedExpenses;

        if (trips.isNotEmpty) {
          if (selectedTrip != null) {
            selectedTrip = trips.firstWhere(
              (trip) => trip.id == selectedTrip!.id,
              orElse: () => trips.first,
            );
          } else {
            selectedTrip = trips.first;
          }
        } else {
          selectedTrip = null;
        }

        isLoading = false;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
      });

      showMessage('Failed to load expenses: $e');
    }
  }

  Future<void> addExpense(Expense expense) async {
    if (expense.tripId == null || expense.paidById == null) {
      showMessage('Trip or payer information is missing.');

      return;
    }

    try {
      await ExpenseService.addExpense(
        tripId: expense.tripId!,
        title: expense.name,
        category: expense.category,
        amount: expense.amount,
        paidById: expense.paidById!,
        splitMethod: expense.splitMethod,
        splits: expense.splitMethod == 'Custom'
            ? expense.splits
                  .map<Map<String, dynamic>>(
                    (split) => Map<String, dynamic>.from(split),
                  )
                  .toList()
            : null,
      );

      if (!mounted) {
        return;
      }

      final selectedTripId = expense.tripId;

      await loadData();

      if (!mounted) {
        return;
      }

      if (selectedTripId != null && trips.isNotEmpty) {
        setState(() {
          selectedTrip = trips.firstWhere(
            (trip) => trip.id == selectedTripId,
            orElse: () => trips.first,
          );
        });
      }

      showMessage('Expense added successfully.');
    } catch (e) {
      if (!mounted) {
        return;
      }

      showMessage('Failed to add expense: $e');
    }
  }

  Future<void> updateExpense(Expense oldExpense, Expense updatedExpense) async {
    if (oldExpense.id == null) {
      return;
    }

    if (updatedExpense.tripId == null || updatedExpense.paidById == null) {
      showMessage('Trip or payer information is missing.');

      return;
    }

    try {
      await ExpenseService.updateExpense(
        id: oldExpense.id!,
        tripId: updatedExpense.tripId!,
        title: updatedExpense.name,
        category: updatedExpense.category,
        amount: updatedExpense.amount,
        paidById: updatedExpense.paidById!,
        splitMethod: updatedExpense.splitMethod,
        splits: updatedExpense.splitMethod == 'Custom'
            ? updatedExpense.splits
                  .map<Map<String, dynamic>>(
                    (split) => Map<String, dynamic>.from(split),
                  )
                  .toList()
            : null,
      );

      if (!mounted) {
        return;
      }

      final selectedTripId = updatedExpense.tripId;

      await loadData();

      if (!mounted) {
        return;
      }

      if (selectedTripId != null && trips.isNotEmpty) {
        setState(() {
          selectedTrip = trips.firstWhere(
            (trip) => trip.id == selectedTripId,
            orElse: () => trips.first,
          );
        });
      }

      showMessage('Expense updated successfully.');
    } catch (e) {
      if (!mounted) {
        return;
      }

      showMessage('Failed to update expense: $e');
    }
  }

  Future<void> deleteExpense(Expense expense) async {
    if (expense.id == null) {
      return;
    }

    try {
      await ExpenseService.deleteExpense(expense.id!);

      await loadData();

      if (!mounted) {
        return;
      }

      showMessage('Expense deleted successfully.');
    } catch (e) {
      if (!mounted) {
        return;
      }

      showMessage('Failed to delete expense: $e');
    }
  }

  void showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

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

  Color getCategoryColor(String category) {
    if (category == 'Lodging') {
      return Colors.blue;
    }

    if (category == 'Food') {
      return Colors.orange;
    }

    if (category == 'Transport') {
      return Colors.green;
    }

    if (category == 'Activities') {
      return Colors.purple;
    }

    return Colors.pink;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : trips.isEmpty
            ? const Center(child: Text('No trips found.'))
            : buildExpensePage(),
      ),
      floatingActionButton: trips.isEmpty
          ? null
          : FloatingActionButton.extended(
              backgroundColor: const Color(0xFF6D5DF6),
              onPressed: openAddExpenseScreen,
              icon: const Icon(Icons.add, color: Colors.white),
              label: const Text(
                'Add Expense',
                style: TextStyle(color: Colors.white),
              ),
            ),
    );
  }

  Widget buildExpensePage() {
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

              buildBudgetCard(),

              const SizedBox(height: 22),

              Row(
                children: [
                  Expanded(
                    child: summaryBox(
                      'Spent',
                      'RM ${totalSpent.toStringAsFixed(0)}',
                      Icons.payments,
                      const Color(0xFFEFF6FF),
                      const Color(0xFF2563EB),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: summaryBox(
                      'Total Budget',
                      'RM ${totalBudget.toStringAsFixed(0)}',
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
                    '${filteredExpenses.length} total',
                    style: const TextStyle(color: Color(0xFF6D5DF6)),
                  ),
                ],
              ),

              const SizedBox(height: 12),

              if (filteredExpenses.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(
                    child: Text(
                      'No expenses for this trip yet',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filteredExpenses.length,
                itemBuilder: (context, index) {
                  final expense = filteredExpenses[index];

                  return GestureDetector(
                    onTap: () {
                      openExpenseDetails(expense);
                    },
                    child: expenseCard(expense),
                  );
                },
              ),

              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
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
        child: DropdownButton<int>(
          value: selectedTrip?.id,
          isExpanded: true,
          items: trips.map((trip) {
            return DropdownMenuItem<int>(
              value: trip.id,
              child: Text('${trip.destination} - ${trip.tripName}'),
            );
          }).toList(),
          onChanged: (tripId) {
            if (tripId == null) {
              return;
            }

            setState(() {
              selectedTrip = trips.firstWhere((trip) => trip.id == tripId);
            });
          },
        ),
      ),
    );
  }

  Widget buildBudgetCard() {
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
                  selectedTrip?.tripName ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  selectedTrip?.destination ?? '',
                  style: const TextStyle(color: Colors.white70),
                ),

                const SizedBox(height: 18),

                Text(
                  'RM ${remainingBudget.toStringAsFixed(0)} left',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const Text(
                  'remaining budget',
                  style: TextStyle(color: Colors.white70),
                ),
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
                  value: budgetProgress,
                  strokeWidth: 12,
                  backgroundColor: Colors.white24,
                  color: Colors.white,
                ),
              ),

              Text(
                '$budgetUsed%',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> openAddExpenseScreen() async {
    if (selectedTrip == null) {
      return;
    }

    final Expense? newExpense = await Navigator.push<Expense>(
      context,
      MaterialPageRoute(
        builder: (_) => AddEditExpenseScreen(defaultTripId: selectedTrip!.id),
      ),
    );

    if (!mounted) {
      return;
    }

    if (newExpense != null) {
      await addExpense(newExpense);
    }
  }

  Future<void> openExpenseDetails(Expense expense) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => ExpenseDetailScreen(expense: expense)),
    );

    if (!mounted) {
      return;
    }

    if (result == 'edit') {
      final Expense? updatedExpense = await Navigator.push<Expense>(
        context,
        MaterialPageRoute(
          builder: (_) => AddEditExpenseScreen(expense: expense),
        ),
      );

      if (!mounted) {
        return;
      }

      if (updatedExpense != null) {
        await updateExpense(expense, updatedExpense);
      }
    }

    if (result == 'delete') {
      await deleteExpense(expense);
    }
  }

  Widget summaryBox(
    String title,
    String value,
    IconData icon,
    Color bgColor,
    Color iconColor,
  ) {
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

          Text(
            value,
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget expenseCard(Expense expense) {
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
            child: Icon(
              getCategoryIcon(expense.category),
              color: getCategoryColor(expense.category),
            ),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),

                Text(
                  '${expense.country} • ${expense.paidBy} paid',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
          ),

          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'RM ${expense.amount.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),

              if (expense.splitMethod == 'Equal')
                Text(
                  'RM ${expense.perPerson.toStringAsFixed(2)}/person',
                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                )
              else
                const Text(
                  'Custom split',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
