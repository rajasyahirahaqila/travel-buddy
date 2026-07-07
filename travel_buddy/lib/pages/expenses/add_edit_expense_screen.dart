import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../models/member.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';

class AddEditExpenseScreen extends StatefulWidget {
  final Expense? expense;
  final int? defaultTripId;

  const AddEditExpenseScreen({super.key, this.expense, this.defaultTripId});

  @override
  State<AddEditExpenseScreen> createState() => _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends State<AddEditExpenseScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController amountController = TextEditingController();

  final List<String> categories = [
    'Lodging',
    'Food',
    'Transport',
    'Activities',
    'Shopping',
  ];

  final List<String> splitMethods = ['Equal', 'Custom'];

  List<Trip> trips = [];
  List<Member> members = [];

  Trip? selectedTrip;
  Member? selectedPayer;

  String selectedCategory = 'Food';
  String selectedSplitMethod = 'Equal';

  final Map<int, TextEditingController> customSplitControllers = {};

  bool isLoading = true;
  bool isLoadingMembers = false;
  bool isSaving = false;

  String? errorMessage;

  bool get isEditing => widget.expense != null;

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      nameController.text = widget.expense!.name;
      amountController.text = widget.expense!.amount.toStringAsFixed(2);
      selectedCategory = widget.expense!.category;
      selectedSplitMethod = widget.expense!.splitMethod;
    }

    loadTrips();
  }

  Future<void> loadTrips() async {
    try {
      final loadedTrips = await TripService.getTrips();

      if (!mounted) {
        return;
      }

      setState(() {
        trips = loadedTrips;
      });

      if (trips.isEmpty) {
        setState(() {
          isLoading = false;
          errorMessage = 'No trips found.';
        });

        return;
      }

      int? tripId;

      if (isEditing) {
        tripId = widget.expense!.tripId;
      } else {
        tripId = widget.defaultTripId;
      }

      Trip tripToLoad;

      if (tripId != null) {
        tripToLoad = trips.firstWhere(
          (trip) => trip.id == tripId,
          orElse: () => trips.first,
        );
      } else {
        tripToLoad = trips.first;
      }

      await loadTripMembers(tripToLoad.id);
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  Future<void> loadTripMembers(int tripId) async {
    if (mounted) {
      setState(() {
        isLoadingMembers = true;
      });
    }

    try {
      final fullTrip = await TripService.getTrip(tripId);

      if (!mounted) {
        return;
      }

      clearCustomControllers();

      setState(() {
        selectedTrip = fullTrip;
        members = fullTrip.members;

        if (members.isNotEmpty) {
          if (isEditing && widget.expense!.paidById != null) {
            selectedPayer = members.firstWhere(
              (member) => member.userId == widget.expense!.paidById,
              orElse: () => members.first,
            );
          } else {
            selectedPayer = members.first;
          }
        } else {
          selectedPayer = null;
        }

        createCustomControllers();

        isLoading = false;
        isLoadingMembers = false;
        errorMessage = null;
      });
    } catch (e) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoading = false;
        isLoadingMembers = false;
        errorMessage = e.toString();
      });
    }
  }

  void createCustomControllers() {
    for (final member in members) {
      double startingAmount = 0;

      if (isEditing && selectedSplitMethod == 'Custom') {
        for (final split in widget.expense!.splits) {
          if (split['user_id'] == member.userId) {
            startingAmount =
                double.tryParse(split['amount_owed'].toString()) ?? 0;

            break;
          }
        }
      }

      customSplitControllers[member.userId] = TextEditingController(
        text: startingAmount > 0 ? startingAmount.toStringAsFixed(2) : '',
      );
    }
  }

  void clearCustomControllers() {
    for (final controller in customSplitControllers.values) {
      controller.dispose();
    }

    customSplitControllers.clear();
  }

  double get enteredAmount {
    return double.tryParse(amountController.text.trim()) ?? 0;
  }

  double get equalAmountPerPerson {
    if (members.isEmpty) {
      return 0;
    }

    return enteredAmount / members.length;
  }

  double get customTotal {
    double total = 0;

    for (final controller in customSplitControllers.values) {
      total += double.tryParse(controller.text.trim()) ?? 0;
    }

    return total;
  }

  double get customRemaining {
    return enteredAmount - customTotal;
  }

  List<Map<String, dynamic>> buildCustomSplits() {
    return members.map((member) {
      final controller = customSplitControllers[member.userId];

      return {
        'user_id': member.userId,
        'amount': double.tryParse(controller?.text.trim() ?? '') ?? 0,
      };
    }).toList();
  }

  Future<void> saveExpense() async {
    final name = nameController.text.trim();
    final amount = double.tryParse(amountController.text.trim());

    if (name.isEmpty) {
      showMessage('Please enter the expense name.');
      return;
    }

    if (amount == null || amount <= 0) {
      showMessage('Please enter a valid amount.');
      return;
    }

    if (selectedTrip == null) {
      showMessage('Please select a trip.');
      return;
    }

    if (members.isEmpty) {
      showMessage('This trip has no members.');
      return;
    }

    if (selectedPayer == null) {
      showMessage('Please select who paid.');
      return;
    }

    if (selectedSplitMethod == 'Custom') {
      for (final member in members) {
        final controller = customSplitControllers[member.userId];

        final value = double.tryParse(controller?.text.trim() ?? '');

        if (value == null || value < 0) {
          showMessage('Please enter a valid amount for ${member.name}.');

          return;
        }
      }

      if ((customTotal - amount).abs() > 0.01) {
        showMessage(
          'Custom split total must equal RM ${amount.toStringAsFixed(2)}.',
        );

        return;
      }
    }

    final resultExpense = Expense(
      id: widget.expense?.id,
      tripId: selectedTrip!.id,
      paidById: selectedPayer!.userId,
      name: name,
      category: selectedCategory,
      amount: amount,
      paidBy: selectedPayer!.name,
      splitMethod: selectedSplitMethod,
      participants: members.length,
      perPerson: selectedSplitMethod == 'Equal' ? equalAmountPerPerson : 0,
      country: selectedTrip!.destination,
      tripName: selectedTrip!.tripName,
      splits: selectedSplitMethod == 'Custom' ? buildCustomSplits() : [],
    );

    setState(() {
      isSaving = true;
    });

    if (!mounted) {
      return;
    }

    Navigator.pop(context, resultExpense);
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  IconData getCategoryIcon(String category) {
    switch (category) {
      case 'Lodging':
        return Icons.hotel;

      case 'Food':
        return Icons.restaurant;

      case 'Transport':
        return Icons.directions_car;

      case 'Activities':
        return Icons.local_activity;

      default:
        return Icons.shopping_bag;
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    amountController.dispose();
    clearCustomControllers();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? buildErrorScreen()
            : buildForm(),
      ),
    );
  }

  Widget buildErrorScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 50, color: Colors.redAccent),
            const SizedBox(height: 12),
            Text(
              errorMessage ?? 'Something went wrong.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  isLoading = true;
                  errorMessage = null;
                });

                loadTrips();
              },
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 430),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildHeader(),

              const SizedBox(height: 25),

              buildAmountField(),

              const SizedBox(height: 20),

              buildTitle('What was it for?'),

              const SizedBox(height: 8),

              buildTextField(
                controller: nameController,
                hint: 'e.g. Dinner, Hotel, Transport',
                icon: Icons.receipt_long,
              ),

              const SizedBox(height: 20),

              buildTitle('Trip'),

              const SizedBox(height: 8),

              buildTripDropdown(),

              const SizedBox(height: 8),

              if (selectedTrip != null)
                Text(
                  'Destination: ${selectedTrip!.destination}',
                  style: const TextStyle(color: Colors.grey),
                ),

              const SizedBox(height: 20),

              buildTitle('Category'),

              const SizedBox(height: 10),

              buildCategories(),

              const SizedBox(height: 20),

              buildTitle('Paid by'),

              const SizedBox(height: 10),

              isLoadingMembers
                  ? const Center(child: CircularProgressIndicator())
                  : buildPayers(),

              const SizedBox(height: 20),

              buildTitle('Split method'),

              const SizedBox(height: 10),

              buildSplitMethods(),

              const SizedBox(height: 20),

              if (selectedSplitMethod == 'Equal') buildEqualSplit(),

              if (selectedSplitMethod == 'Custom') buildCustomSplit(),

              const SizedBox(height: 25),

              buildSaveButton(),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildHeader() {
    return Row(
      children: [
        IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Icon(Icons.arrow_back_ios_new),
        ),
        Text(
          isEditing ? 'Edit Expense' : 'Add Expense',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

 Widget buildAmountField() {
  return Column(
    children: [
      const Text(
        'Amount',
        style: TextStyle(
          color: Colors.grey,
        ),
      ),

      const SizedBox(height: 8),

      Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Text(
            'RM',
            style: TextStyle(
              fontSize: 38,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(width: 10),

          IntrinsicWidth(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: 60,
                maxWidth: 200,
              ),
              child: TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                ),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  hintText: '0.00',
                  isDense: true,
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: (_) {
                  setState(() {});
                },
              ),
            ),
          ),
        ],
      ),
    ],
  );
}
  Widget buildTripDropdown() {
    return DropdownButtonFormField<int>(
      initialValue: selectedTrip?.id,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
      items: trips.map((trip) {
        return DropdownMenuItem<int>(
          value: trip.id,
          child: Text(trip.tripName),
        );
      }).toList(),
      onChanged: isLoadingMembers
          ? null
          : (tripId) {
              if (tripId == null) {
                return;
              }

              loadTripMembers(tripId);
            },
    );
  }

  Widget buildCategories() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((category) {
          final selected = selectedCategory == category;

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
                    color: selected ? Colors.orange : Colors.grey,
                  ),
                  const SizedBox(height: 5),
                  Text(category),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget buildPayers() {
    if (members.isEmpty) {
      return const Text('No members found for this trip.');
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: members.map((member) {
        final selected = selectedPayer?.userId == member.userId;

        return ChoiceChip(
          label: Text(member.name),
          selected: selected,
          selectedColor: const Color(0xFF111827),
          labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
          onSelected: (_) {
            setState(() {
              selectedPayer = member;
            });
          },
        );
      }).toList(),
    );
  }

  Widget buildSplitMethods() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF3F8),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: splitMethods.map((method) {
          final selected = selectedSplitMethod == method;

          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedSplitMethod = method;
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
                      fontWeight: selected
                          ? FontWeight.bold
                          : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget buildEqualSplit() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Split equally between ${members.length} members',
          style: const TextStyle(color: Colors.grey),
        ),

        const SizedBox(height: 12),

        ...members.map((member) {
          return buildMemberAmountCard(
            member: member,
            amount: equalAmountPerPerson,
          );
        }),
      ],
    );
  }

  Widget buildCustomSplit() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ...members.map((member) {
          final controller = customSplitControllers[member.userId];

          return Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                buildAvatar(member),

                const SizedBox(width: 12),

                Expanded(
                  child: Text(
                    member.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),

                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    textAlign: TextAlign.right,
                    decoration: InputDecoration(
                      prefixText: 'RM ',
                      hintText: '0.00',
                      filled: true,
                      fillColor: const Color(0xFFF7F9FC),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (_) {
                      setState(() {});
                    },
                  ),
                ),
              ],
            ),
          );
        }),

        const SizedBox(height: 10),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            children: [
              buildSummaryRow('Expense amount', enteredAmount),
              const SizedBox(height: 8),
              buildSummaryRow('Custom total', customTotal),
              const Divider(),
              buildSummaryRow('Remaining', customRemaining),
            ],
          ),
        ),

        if (customRemaining.abs() > 0.01)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              customRemaining > 0
                  ? 'RM ${customRemaining.toStringAsFixed(2)} still needs to be assigned.'
                  : 'Custom amounts exceed the expense by RM ${customRemaining.abs().toStringAsFixed(2)}.',
              style: const TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
      ],
    );
  }

  Widget buildMemberAmountCard({
    required Member member,
    required double amount,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          buildAvatar(member),

          const SizedBox(width: 12),

          Expanded(
            child: Text(
              member.name,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),

          Text(
            'RM ${amount.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget buildAvatar(Member member) {
    final name = member.name.trim();

    String initials = '?';

    if (name.isNotEmpty) {
      final words = name.split(' ');

      if (words.length >= 2) {
        initials = '${words.first[0]}${words.last[0]}'.toUpperCase();
      } else {
        initials = name.length >= 2
            ? name.substring(0, 2).toUpperCase()
            : name.substring(0, 1).toUpperCase();
      }
    }

    return CircleAvatar(
      backgroundColor: const Color(0xFF5B5BD6),
      child: Text(
        initials,
        style: const TextStyle(color: Colors.white, fontSize: 12),
      ),
    );
  }

  Widget buildSummaryRow(String title, double amount) {
    return Row(
      children: [
        Text(title, style: const TextStyle(color: Colors.grey)),
        const Spacer(),
        Text(
          'RM ${amount.toStringAsFixed(2)}',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 58,
      child: ElevatedButton.icon(
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF22C58B),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
        onPressed: isSaving ? null : saveExpense,
        icon: isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : const Icon(Icons.check, color: Colors.white),
        label: Text(
          isEditing
              ? 'Save Expense • RM ${enteredAmount.toStringAsFixed(2)}'
              : 'Add Expense • RM ${enteredAmount.toStringAsFixed(2)}',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget buildTitle(String title) {
    return Text(title, style: const TextStyle(fontWeight: FontWeight.w600));
  }

  Widget buildTextField({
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
}
