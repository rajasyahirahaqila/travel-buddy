import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../models/member.dart';
import '../../models/trip.dart';
import '../../services/api_client.dart';
import '../../services/currency_service.dart';
import '../../services/expense_service.dart';
import '../../services/member_service.dart';
import '../../services/trip_service.dart';
import '../../services/upload_service.dart';
import '../../utils/money.dart';

// Add or edit an expense. Saving goes through the Travel Buddy API, which
// converts the currency, splits the amount and updates the budget. Pops
// with a [BudgetResult] when saved.
class AddEditExpenseScreen extends StatefulWidget {
  final Expense? expense;
  final String? defaultTripId;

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

  // Label shown -> splitType sent to the API.
  final Map<String, String> splitMethods = const {
    'Equal': 'equal',
    'Selected': 'selected',
    'Custom': 'custom',
  };

  List<Trip> trips = [];
  List<Member> members = [];
  StreamSubscription<List<Member>>? _membersSub;

  Trip? selectedTrip;
  String? selectedPayerId;

  String selectedCategory = 'Food';
  String selectedSplitMethod = 'Equal';
  String currency = 'MYR';

  // For "Selected": who shares the expense.
  final Set<String> selectedMemberIds = {};

  // For "Custom": amount per member, in the trip's base currency.
  final Map<String, TextEditingController> customSplitControllers = {};

  // Exchange-rate preview (from /api/currency/rate).
  RateInfo? rate;
  bool isLoadingRate = false;
  String? rateError;
  int _rateRequest = 0;

  // Optional receipt photo (Cloudinary).
  String? receiptUrl;
  bool isUploadingReceipt = false;

  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  bool get isEditing => widget.expense != null;
  String get baseCurrency => selectedTrip?.baseCurrency ?? 'MYR';
  bool get isForeign => currency != baseCurrency;

  @override
  void initState() {
    super.initState();

    final e = widget.expense;
    if (e != null) {
      nameController.text = e.name;
      amountController.text = centsToInput(e.originalAmountCents);
      selectedCategory = categories.contains(e.category) ? e.category : 'Food';
      selectedSplitMethod = e.splitLabel;
      currency = e.currency;
      selectedPayerId = e.paidBy;
      if (e.splitType == 'selected') selectedMemberIds.addAll(e.splits.keys);
      receiptUrl = e.receiptUrl;
    }

    loadTrips();
  }

  Future<void> loadTrips() async {
    try {
      final loadedTrips = await TripService.streamMyTrips().first;
      if (!mounted) return;

      if (loadedTrips.isEmpty) {
        setState(() {
          isLoading = false;
          errorMessage = 'No trips found.';
        });
        return;
      }

      final wantedId = isEditing ? widget.expense!.tripId : widget.defaultTripId;
      final trip = loadedTrips.firstWhere(
        (t) => t.id == wantedId,
        orElse: () => loadedTrips.first,
      );

      setState(() => trips = loadedTrips);
      selectTrip(trip, keepCurrency: isEditing);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  // Switches to [trip] and listens to its members.
  void selectTrip(Trip trip, {bool keepCurrency = false}) {
    setState(() {
      selectedTrip = trip;
      if (!keepCurrency) currency = trip.baseCurrency;
      members = [];
    });
    _refreshRate();

    _membersSub?.cancel();
    _membersSub = MemberService.streamMembers(trip.id).listen(
      (loaded) {
        if (!mounted) return;
        setState(() {
          members = loaded;
          final ids = loaded.map((m) => m.id).toSet();
          if (selectedPayerId == null || !ids.contains(selectedPayerId)) {
            // Keep a former member as payer when editing their old expense.
            if (!(isEditing && selectedPayerId == widget.expense!.paidBy)) {
              selectedPayerId = loaded.isNotEmpty ? loaded.first.id : null;
            }
          }
          if (!isEditing && selectedMemberIds.isEmpty) {
            selectedMemberIds.addAll(ids);
          }
          selectedMemberIds.removeWhere((id) => !ids.contains(id));
          _syncCustomControllers();
          isLoading = false;
          errorMessage = null;
        });
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          isLoading = false;
          errorMessage = e.toString();
        });
      },
    );
  }

  // One text field per member, pre-filled from the expense when editing.
  void _syncCustomControllers() {
    for (final m in members) {
      customSplitControllers.putIfAbsent(m.id, () {
        final e = widget.expense;
        final cents = (e != null && e.splitType == 'custom') ? e.splits[m.id] : null;
        return TextEditingController(text: cents != null ? centsToInput(cents) : '');
      });
    }
  }

  // Fetches the exchange rate for the preview whenever the currency changes.
  Future<void> _refreshRate() async {
    if (!isForeign) {
      setState(() {
        rate = null;
        rateError = null;
        isLoadingRate = false;
      });
      return;
    }

    // Editing in the original currency: the API keeps the saved rate, so
    // preview with it too (custom splits must match the same total).
    final e = widget.expense;
    if (e != null && e.currency == currency) {
      setState(() {
        rate = RateInfo(
          from: e.currency,
          to: baseCurrency,
          date: e.rateDate ?? e.expenseDate,
          rate: e.exchangeRate,
          stale: e.rateStale,
        );
        rateError = null;
        isLoadingRate = false;
      });
      return;
    }

    final request = ++_rateRequest;
    setState(() {
      isLoadingRate = true;
      rateError = null;
    });
    try {
      final result = await CurrencyService.getRate(
        from: currency,
        to: baseCurrency,
        date: widget.expense?.expenseDate,
      );
      if (!mounted || request != _rateRequest) return;
      setState(() {
        rate = result;
        isLoadingRate = false;
      });
    } catch (e) {
      if (!mounted || request != _rateRequest) return;
      setState(() {
        rate = null;
        isLoadingRate = false;
        rateError = e.toString();
      });
    }
  }

  // ------------------------------------------------------------ amounts

  int get enteredCents => parseToCents(amountController.text) ?? 0;

  // Amount in the trip's base currency, as the API will calculate it.
  int? get convertedCents {
    if (!isForeign) return enteredCents;
    if (rate == null) return null;
    return (enteredCents * rate!.rate).round();
  }

  List<Member> get participants {
    switch (selectedSplitMethod) {
      case 'Selected':
        return members.where((m) => selectedMemberIds.contains(m.id)).toList();
      default:
        return members;
    }
  }

  // Same rule as the API: equal shares, leftover cents go to the payer
  // first, then to the others in ascending UID order.
  Map<String, int> previewEqualSplit(int amountCents, List<Member> people) {
    if (people.isEmpty) return {};
    final base = amountCents ~/ people.length;
    var remainder = amountCents - base * people.length;
    final shares = {for (final m in people) m.id: base};
    final ids = people.map((m) => m.id).toList()..sort();
    final order = ids.contains(selectedPayerId)
        ? [selectedPayerId!, ...ids.where((id) => id != selectedPayerId)]
        : ids;
    for (var i = 0; remainder > 0; i++, remainder--) {
      shares[order[i]] = shares[order[i]]! + 1;
    }
    return shares;
  }

  int get customTotalCents => members.fold(
        0,
        (sum, m) => sum + (parseToCents(customSplitControllers[m.id]?.text ?? '') ?? 0),
      );

  // ------------------------------------------------------------ save

  Future<void> saveExpense() async {
    final name = nameController.text.trim();
    final amountCents = parseToCents(amountController.text);

    if (name.isEmpty) {
      showMessage('Please enter the expense name.');
      return;
    }
    if (amountCents == null || amountCents <= 0) {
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
    if (selectedPayerId == null) {
      showMessage('Please select who paid.');
      return;
    }

    final splitType = splitMethods[selectedSplitMethod]!;
    Map<String, int>? customSplits;

    if (splitType == 'selected' && selectedMemberIds.isEmpty) {
      showMessage('Select at least one person to share this expense.');
      return;
    }

    if (splitType == 'custom') {
      final target = convertedCents;
      if (target == null) {
        showMessage('Waiting for the exchange rate. Please try again in a moment.');
        return;
      }
      customSplits = {};
      for (final m in members) {
        final text = customSplitControllers[m.id]?.text ?? '';
        final cents = text.trim().isEmpty ? 0 : parseToCents(text);
        if (cents == null || cents < 0) {
          showMessage('Please enter a valid amount for ${m.name}.');
          return;
        }
        if (cents > 0) customSplits[m.id] = cents;
      }
      if (customTotalCents != target) {
        showMessage(
          'Custom split total must equal ${formatMoney(target, baseCurrency)}.',
        );
        return;
      }
    }

    final body = ExpenseService.body(
      name: name,
      category: selectedCategory,
      notes: widget.expense?.notes,
      currency: currency,
      originalAmountCents: amountCents,
      paidBy: selectedPayerId!,
      splitType: splitType,
      selectedMembers: selectedMemberIds.toList(),
      customSplits: customSplits,
      receiptUrl: receiptUrl ?? '',
      expenseDate: widget.expense?.expenseDate ?? _today(),
    );

    setState(() => isSaving = true);
    try {
      final result = isEditing
          ? await ExpenseService.updateExpense(selectedTrip!.id, widget.expense!.id, body)
          : await ExpenseService.addExpense(selectedTrip!.id, body);
      if (!mounted) return;
      Navigator.pop(context, result);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      showMessage(e.message);
    } catch (e) {
      if (!mounted) return;
      setState(() => isSaving = false);
      showMessage('Could not save the expense: $e');
    }
  }

  String _today() {
    final d = DateTime.now();
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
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
    _membersSub?.cancel();
    nameController.dispose();
    amountController.dispose();
    for (final c in customSplitControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  // ------------------------------------------------------------ UI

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
            Text(errorMessage ?? 'Something went wrong.', textAlign: TextAlign.center),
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
              buildPayers(),
              const SizedBox(height: 20),
              buildTitle('Split method'),
              const SizedBox(height: 10),
              buildSplitMethods(),
              const SizedBox(height: 20),
              if (selectedSplitMethod == 'Equal') buildEqualSplit(),
              if (selectedSplitMethod == 'Selected') buildSelectedSplit(),
              if (selectedSplitMethod == 'Custom') buildCustomSplit(),
              const SizedBox(height: 20),
              buildTitle('Receipt (optional)'),
              const SizedBox(height: 10),
              buildReceipt(),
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
          onPressed: isSaving ? null : () => Navigator.pop(context),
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
        const Text('Amount', style: TextStyle(color: Colors.grey)),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Tap the currency to change it.
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: isSaving ? null : pickCurrency,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currencyLabel(currency),
                      style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 28),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            IntrinsicWidth(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 60, maxWidth: 200),
                child: TextField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    hintText: '0.00',
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
            ),
          ],
        ),
        if (isForeign) ...[
          const SizedBox(height: 6),
          buildConversionPreview(),
        ],
      ],
    );
  }

  // "≈ RM 900.00 (1 JPY = 0.0300 MYR)"
  Widget buildConversionPreview() {
    if (isLoadingRate) {
      return const Text('Getting exchange rate…', style: TextStyle(color: Colors.grey));
    }
    if (rateError != null) {
      return Text(rateError!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent));
    }
    if (rate == null) return const SizedBox.shrink();
    return Column(
      children: [
        Text(
          '≈ ${formatMoney(convertedCents ?? 0, baseCurrency)} '
          '(1 $currency = ${rate!.rate.toStringAsFixed(4)} $baseCurrency)',
          style: const TextStyle(color: Color(0xFF5B5BD6), fontWeight: FontWeight.w600),
        ),
        Text(
          rate!.stale
              ? 'Live rate unavailable: using the last saved rate (${rate!.date})'
              : 'Rate date ${rate!.date}',
          style: TextStyle(color: rate!.stale ? Colors.orange : Colors.grey, fontSize: 12),
        ),
      ],
    );
  }

  Future<void> pickCurrency() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Currency paid in', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            ...kSupportedCurrencies.map((code) => ListTile(
                  title: Text(code),
                  subtitle: code == baseCurrency ? const Text('Trip currency') : null,
                  trailing: code == currency ? const Icon(Icons.check, color: Color(0xFF5B5BD6)) : null,
                  onTap: () => Navigator.pop(context, code),
                )),
          ],
        ),
      ),
    );
    if (picked == null || picked == currency) return;
    setState(() => currency = picked);
    _refreshRate();
  }

  Widget buildTripDropdown() {
    return DropdownButtonFormField<String>(
      initialValue: selectedTrip?.id,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
      ),
      items: trips
          .map((trip) => DropdownMenuItem<String>(value: trip.id, child: Text(trip.tripName)))
          .toList(),
      // An expense cannot move to another trip.
      onChanged: isEditing || isSaving
          ? null
          : (tripId) {
              if (tripId == null) return;
              selectedMemberIds.clear();
              selectTrip(trips.firstWhere((t) => t.id == tripId));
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
            onTap: () => setState(() => selectedCategory = category),
            child: Container(
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFFFF7E6) : Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: selected ? Colors.orange : Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Icon(getCategoryIcon(category), color: selected ? Colors.orange : Colors.grey),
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
    if (members.isEmpty) return const Text('No members found for this trip.');
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: members.map((member) {
        final selected = selectedPayerId == member.id;
        return ChoiceChip(
          label: Text(member.name),
          selected: selected,
          selectedColor: const Color(0xFF111827),
          labelStyle: TextStyle(color: selected ? Colors.white : Colors.black),
          onSelected: (_) => setState(() => selectedPayerId = member.id),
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
        children: splitMethods.keys.map((method) {
          final selected = selectedSplitMethod == method;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => selectedSplitMethod = method),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    method,
                    style: TextStyle(fontWeight: selected ? FontWeight.bold : FontWeight.normal),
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
    final shares = previewEqualSplit(convertedCents ?? 0, members);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Split equally between ${members.length} members',
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 12),
        ...members.map((m) => buildMemberAmountCard(member: m, cents: shares[m.id] ?? 0)),
      ],
    );
  }

  Widget buildSelectedSplit() {
    final people = participants;
    final shares = previewEqualSplit(convertedCents ?? 0, people);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Split equally between ${people.length} selected '
          '${people.length == 1 ? 'person' : 'people'}',
          style: const TextStyle(color: Colors.grey),
        ),
        const SizedBox(height: 12),
        ...members.map((m) {
          final included = selectedMemberIds.contains(m.id);
          return GestureDetector(
            onTap: () => setState(() {
              included ? selectedMemberIds.remove(m.id) : selectedMemberIds.add(m.id);
            }),
            child: buildMemberAmountCard(
              member: m,
              cents: included ? (shares[m.id] ?? 0) : 0,
              leading: Checkbox(
                value: included,
                activeColor: const Color(0xFF5B5BD6),
                onChanged: (v) => setState(() {
                  v == true ? selectedMemberIds.add(m.id) : selectedMemberIds.remove(m.id);
                }),
              ),
              dimmed: !included,
            ),
          );
        }),
      ],
    );
  }

  Widget buildCustomSplit() {
    final target = convertedCents;
    final remaining = (target ?? 0) - customTotalCents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isForeign)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Enter each share in ${currencyLabel(baseCurrency)} (the trip currency).',
              style: const TextStyle(color: Colors.grey),
            ),
          ),
        ...members.map((member) {
          final controller = customSplitControllers[member.id];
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
                  child: Text(member.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
                SizedBox(
                  width: 130,
                  child: TextField(
                    controller: controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    textAlign: TextAlign.right,
                    decoration: InputDecoration(
                      prefixText: '${currencyLabel(baseCurrency)} ',
                      hintText: '0.00',
                      filled: true,
                      fillColor: const Color(0xFFF7F9FC),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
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
              buildSummaryRow('Expense amount', target ?? 0),
              const SizedBox(height: 8),
              buildSummaryRow('Custom total', customTotalCents),
              const Divider(),
              buildSummaryRow('Remaining', remaining),
            ],
          ),
        ),
        if (target != null && remaining != 0)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(
              remaining > 0
                  ? '${formatMoney(remaining, baseCurrency)} still needs to be assigned.'
                  : 'Custom amounts exceed the expense by ${formatMoney(-remaining, baseCurrency)}.',
              style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w500),
            ),
          ),
      ],
    );
  }

  Widget buildMemberAmountCard({
    required Member member,
    required int cents,
    Widget? leading,
    bool dimmed = false,
  }) {
    return Opacity(
      opacity: dimmed ? 0.5 : 1,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            ?leading,
            buildAvatar(member),
            const SizedBox(width: 12),
            Expanded(
              child: Text(member.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            ),
            Text(
              formatMoney(cents, baseCurrency),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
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
      child: Text(initials, style: const TextStyle(color: Colors.white, fontSize: 12)),
    );
  }

  Widget buildSummaryRow(String title, int cents) {
    return Row(
      children: [
        Text(title, style: const TextStyle(color: Colors.grey)),
        const Spacer(),
        Text(formatMoney(cents, baseCurrency), style: const TextStyle(fontWeight: FontWeight.bold)),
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
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        onPressed: isSaving || isUploadingReceipt ? null : saveExpense,
        icon: isSaving
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.check, color: Colors.white),
        label: Text(
          isSaving
              ? 'Saving…'
              : '${isEditing ? 'Save Expense' : 'Add Expense'} • ${formatMoney(enteredCents, currency)}',
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Future<void> addReceipt() async {
    final file = await UploadService.pickImage();
    if (file == null) return;
    setState(() => isUploadingReceipt = true);
    try {
      final url = await UploadService.uploadImage(file, folder: 'receipts');
      if (!mounted) return;
      setState(() => receiptUrl = url);
    } catch (e) {
      if (!mounted) return;
      showMessage('$e');
    } finally {
      if (mounted) setState(() => isUploadingReceipt = false);
    }
  }

  Widget buildReceipt() {
    if (isUploadingReceipt) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Row(
          children: [
            SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            SizedBox(width: 10),
            Text('Uploading receipt…'),
          ],
        ),
      );
    }
    if (receiptUrl == null || receiptUrl!.isEmpty) {
      return OutlinedButton.icon(
        onPressed: isSaving ? null : addReceipt,
        icon: const Icon(Icons.receipt_long),
        label: const Text('Add receipt photo'),
        style: OutlinedButton.styleFrom(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.network(receiptUrl!, width: 64, height: 64, fit: BoxFit.cover),
        ),
        const SizedBox(width: 12),
        const Expanded(child: Text('Receipt attached')),
        TextButton(
          onPressed: isSaving ? null : () => setState(() => receiptUrl = null),
          child: const Text('Remove'),
        ),
      ],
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
