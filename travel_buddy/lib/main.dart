import 'package:flutter/material.dart';
import 'services/expense_service.dart';

void main() {
  runApp(const TravelBuddyApp());
}

class TravelBuddyApp extends StatelessWidget {
  const TravelBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Travel Buddy',
      theme: ThemeData(
        fontFamily: 'Arial',
        scaffoldBackgroundColor: const Color(0xFFF7F9FC),
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF22C58B)),
      ),
      home: const ExpenseScreen(),
    );
  }
}

class Expense {
  int? id;
  String name;
  String category;
  double amount;
  String paidBy;
  String splitMethod;
  int participants;
  double perPerson;
  String country;
  String tripName;

  Expense({
    this.id,
    required this.name,
    required this.category,
    required this.amount,
    required this.paidBy,
    this.splitMethod = 'Equal',
    this.participants = 4,
    this.perPerson = 0,
    required this.country,
    required this.tripName,
  });
}

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  final double totalBudget = 6000;

  String selectedCountry = 'Indonesia';

  final List<String> countries = [
  'Indonesia',
  'China',
  'Malaysia',
];

  final Map<String, String> tripNames = {
  'Indonesia': 'Bali Getaway',
  'China': 'China Discovery',
  'Malaysia': 'Malaysia Escape',
};

  List<Expense> expenses = [];
  bool isLoading = true;

  List<Expense> get filteredExpenses {
    return expenses.where((e) => e.country == selectedCountry).toList();
  }

  double get totalSpent {
    return filteredExpenses.fold(0, (sum, item) => sum + item.amount);
  }

  double get remainingBudget {
    return totalBudget - totalSpent;
  }

  int get budgetUsed {
    return ((totalSpent / totalBudget) * 100).round();
  }

  @override
  void initState() {
    super.initState();
    loadExpenses();
  }

  Future<void> loadExpenses() async {
    try {
      final data = await ExpenseService.getExpenses();

      setState(() {
        expenses = data.map<Expense>((item) {
          return Expense(
            id: item['id'],
            name: item['title'],
            category: item['category'],
            amount: double.parse(item['amount'].toString()),
            paidBy: item['paid_by'],
            splitMethod: item['split_method'] ?? 'Equal',
            participants: item['participants'] ?? 4,
            perPerson: double.parse(item['per_person'].toString()),
            country: item['country'] ?? 'Indonesia',
            tripName: item['trip_name'] ?? 'Bali Getaway',
          );
        }).toList();

        isLoading = false;
      });
    } catch (e) {
      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to load expenses: $e')),
      );
    }
  }

  Future<void> addExpense(Expense expense) async {
    await ExpenseService.addExpense(
      title: expense.name,
      category: expense.category,
      amount: expense.amount,
      paidBy: expense.paidBy,
      splitMethod: expense.splitMethod,
      participants: expense.participants,
      country: expense.country,
      tripName: expense.tripName,
    );

    setState(() {
      selectedCountry = expense.country;
    });

    await loadExpenses();
  }

  Future<void> updateExpense(Expense oldExpense, Expense updatedExpense) async {
    if (oldExpense.id == null) return;

    await ExpenseService.updateExpense(
      id: oldExpense.id!,
      title: updatedExpense.name,
      category: updatedExpense.category,
      amount: updatedExpense.amount,
      paidBy: updatedExpense.paidBy,
      splitMethod: updatedExpense.splitMethod,
      participants: updatedExpense.participants,
      country: updatedExpense.country,
      tripName: updatedExpense.tripName,
    );

    setState(() {
      selectedCountry = updatedExpense.country;
    });

    await loadExpenses();
  }

  Future<void> deleteExpense(Expense expense) async {
    if (expense.id == null) return;

    await ExpenseService.deleteExpense(expense.id!);
    await loadExpenses();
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
    final tripName = tripNames[selectedCountry] ?? 'Trip';

    return Scaffold(
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Center(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 430),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Expenses',
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),

                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: selectedCountry,
                              isExpanded: true,
                              items: countries.map((country) {
                                return DropdownMenuItem(
                                  value: country,
                                  child: Text('$country - ${tripNames[country]}'),
                                );
                              }).toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedCountry = value!;
                                });
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        Container(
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
                                      tripName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 21,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      selectedCountry,
                                      style: const TextStyle(color: Colors.white70),
                                    ),
                                    const SizedBox(height: 18),
                                    Text(
                                      '\$${remainingBudget.toStringAsFixed(0)} left',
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
                                      value: totalSpent / totalBudget,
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
                                  )
                                ],
                              )
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),

                        Row(
                          children: [
                            Expanded(
                              child: summaryBox(
                                'Spent',
                                '\$${totalSpent.toStringAsFixed(0)}',
                                Icons.payments,
                                const Color(0xFFEFF6FF),
                                const Color(0xFF2563EB),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: summaryBox(
                                'Total Budget',
                                '\$${totalBudget.toStringAsFixed(0)}',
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
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                              ),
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
                                'No expenses for this country yet',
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
                              onTap: () async {
                                final result = await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => ExpenseDetailScreen(
                                      expense: expense,
                                    ),
                                  ),
                                );

                                if (result == 'edit') {
                                  final updatedExpense = await Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => AddEditExpenseScreen(
                                        expense: expense,
                                      ),
                                    ),
                                  );

                                  if (updatedExpense != null) {
                                    await updateExpense(expense, updatedExpense);
                                  }
                                }

                                if (result == 'delete') {
                                  await deleteExpense(expense);
                                }
                              },
                              child: expenseCard(expense),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF6D5DF6),
        onPressed: () async {
          final newExpense = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => AddEditExpenseScreen(
                defaultCountry: selectedCountry,
                defaultTripName: tripName,
              ),
            ),
          );

          if (newExpense != null) {
            await addExpense(newExpense);
          }
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Expense',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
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
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
            ),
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
              color: getCategoryColor(expense.category).withOpacity(0.12),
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
                '\$${expense.amount.toStringAsFixed(0)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text(
                '\$${expense.perPerson.toStringAsFixed(0)}/person',
                style: const TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ExpenseDetailScreen extends StatelessWidget {
  final Expense expense;

  const ExpenseDetailScreen({super.key, required this.expense});

  IconData getCategoryIcon(String category) {
    if (category == 'Lodging') return Icons.hotel;
    if (category == 'Food') return Icons.restaurant;
    if (category == 'Transport') return Icons.flight;
    if (category == 'Activities') return Icons.confirmation_number;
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
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back_ios_new),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Expense Details',
                    style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                  ),
                  Text(expense.tripName, style: const TextStyle(color: Colors.grey)),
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
                        Text(expense.category, style: const TextStyle(color: Colors.grey)),
                        const SizedBox(height: 20),
                        Text(
                          '\$${expense.amount.toStringAsFixed(2)}',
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
                  detailRow('Each Person', '\$${expense.perPerson.toStringAsFixed(2)}'),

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
                      onPressed: () => Navigator.pop(context, 'edit'),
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
                      onPressed: () => Navigator.pop(context, 'delete'),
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

class AddEditExpenseScreen extends StatefulWidget {
  final Expense? expense;
  final String? defaultCountry;
  final String? defaultTripName;

  const AddEditExpenseScreen({
    super.key,
    this.expense,
    this.defaultCountry,
    this.defaultTripName,
  });

  @override
  State<AddEditExpenseScreen> createState() => _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends State<AddEditExpenseScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  String selectedCategory = 'Lodging';
  String selectedPaidBy = 'Maya';
  String selectedSplit = 'Equal';
  String selectedCountry = 'Indonesia';
  String selectedTripName = 'Bali Getaway';

  final List<String> categories = [
    'Lodging',
    'Food',
    'Transport',
    'Activities',
    'Shopping',
  ];

  final List<String> members = ['Maya', 'Liam', 'Sofia', 'Noah'];
  final List<String> splitMethods = ['Equal', 'Custom', 'Percentage'];

  final Map<String, String> tripNames = {
    'Indonesia': 'Bali Getaway',
    'China': 'China Discovery',
    'Malaysia': 'Malaysia Escape',
  };

  @override
  void initState() {
    super.initState();

    if (widget.expense != null) {
      nameController.text = widget.expense!.name;
      amountController.text = widget.expense!.amount.toStringAsFixed(0);
      selectedCategory = widget.expense!.category;
      selectedPaidBy = widget.expense!.paidBy;
      selectedSplit = widget.expense!.splitMethod;
      selectedCountry = widget.expense!.country;
      selectedTripName = widget.expense!.tripName;
    } else {
      selectedCountry = widget.defaultCountry ?? 'Indonesia';
      selectedTripName = widget.defaultTripName ?? 'Bali Getaway';
    }
  }

  void saveExpense() {
    if (nameController.text.isEmpty || amountController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill in all fields')),
      );
      return;
    }

    final amount = double.tryParse(amountController.text) ?? 0;
    final perPerson = amount / members.length;

    final expense = Expense(
      id: widget.expense?.id,
      name: nameController.text,
      category: selectedCategory,
      amount: amount,
      paidBy: selectedPaidBy,
      splitMethod: selectedSplit,
      participants: members.length,
      perPerson: perPerson,
      country: selectedCountry,
      tripName: selectedTripName,
    );

    Navigator.pop(context, expense);
  }

  IconData getCategoryIcon(String category) {
    if (category == 'Lodging') return Icons.hotel;
    if (category == 'Food') return Icons.restaurant;
    if (category == 'Transport') return Icons.flight;
    if (category == 'Activities') return Icons.confirmation_number;
    return Icons.shopping_bag;
  }

  @override
  Widget build(BuildContext context) {
    final bool isEditing = widget.expense != null;
    final double amount = double.tryParse(amountController.text) ?? 0;
    final double eachShare = amount / members.length;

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
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_ios_new),
                      ),
                      Text(
                        isEditing ? 'Edit Expense' : 'Add Expense',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 25),

                  const Center(
                    child: Text('Amount', style: TextStyle(color: Colors.grey)),
                  ),

                  TextField(
                    controller: amountController,
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 42,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: '0',
                      prefixText: '\$ ',
                      prefixStyle: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: Colors.black,
                      ),
                      hintStyle: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: Colors.black26,
                      ),
                    ),
                    onChanged: (_) {
                      setState(() {});
                    },
                  ),

                  const SizedBox(height: 15),

                  formTitle('What was it for?'),
                  inputBox(
                    controller: nameController,
                    hint: 'e.g. Dinner at La Favela',
                    icon: Icons.receipt_long,
                  ),

                  const SizedBox(height: 18),

                  formTitle('Country'),
                  const SizedBox(height: 8),
                  dropdownBox(
                    value: selectedCountry,
                    items: tripNames.keys.toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedCountry = value!;
                        selectedTripName = tripNames[value]!;
                      });
                    },
                  ),

                  const SizedBox(height: 18),

                  formTitle('Trip'),
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Text(
                      selectedTripName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),

                  const SizedBox(height: 18),

                  formTitle('Category'),
                  const SizedBox(height: 10),

                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: categories.map((category) {
                        final bool selected = selectedCategory == category;

                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              selectedCategory = category;
                            });
                          },
                          child: Container(
                            margin: const EdgeInsets.only(right: 10),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: selected ? const Color(0xFFFFF7E6) : Colors.white,
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: selected ? Colors.orange : Colors.grey.shade200,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  getCategoryIcon(category),
                                  color: selected ? Colors.orange : Colors.grey.shade600,
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  category,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: selected ? Colors.orange : Colors.grey.shade700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 18),

                  formTitle('Paid by'),
                  const SizedBox(height: 10),

                  Wrap(
                    spacing: 8,
                    children: members.map((member) {
                      final bool selected = selectedPaidBy == member;

                      return ChoiceChip(
                        label: Text(member),
                        selected: selected,
                        selectedColor: const Color(0xFF111827),
                        labelStyle: TextStyle(
                          color: selected ? Colors.white : Colors.black,
                        ),
                        onSelected: (_) {
                          setState(() {
                            selectedPaidBy = member;
                          });
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 18),

                  formTitle('Split method'),
                  const SizedBox(height: 10),

                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF3F8),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: splitMethods.map((method) {
                        final bool selected = selectedSplit == method;

                        return Expanded(
                          child: GestureDetector(
                            onTap: () {
                              setState(() {
                                selectedSplit = method;
                              });
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: selected ? Colors.white : Colors.transparent,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Center(
                                child: Text(
                                  method,
                                  style: TextStyle(
                                    fontWeight:
                                        selected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 18),

                  Column(
                    children: members.map((member) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: const Color(0xFF2563EB),
                              child: Text(
                                member.substring(0, 2).toUpperCase(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                member,
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                            ),
                            Text(
                              '\$${eachShare.toStringAsFixed(2)}',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            )
                          ],
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 20),

                  SizedBox(
                    width: double.infinity,
                    height: 58,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF22C58B),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                      onPressed: saveExpense,
                      icon: const Icon(Icons.check, color: Colors.white),
                      label: Text(
                        isEditing
                            ? 'Save expense • \$${amount.toStringAsFixed(2)}'
                            : 'Add expense • \$${amount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget formTitle(String title) {
    return Text(
      title,
      style: const TextStyle(fontWeight: FontWeight.w600),
    );
  }

  Widget inputBox({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget dropdownBox({
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
      items: items.map((item) {
        return DropdownMenuItem(
          value: item,
          child: Text(item),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}