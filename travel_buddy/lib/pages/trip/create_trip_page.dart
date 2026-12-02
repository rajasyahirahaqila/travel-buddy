import 'package:flutter/material.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';
import '../../utils/money.dart';
import '../../utils/trip_covers.dart';

class CreateTripPage extends StatefulWidget {
  final Trip? trip; // null = Create mode; provided = Edit mode

  const CreateTripPage({super.key, this.trip});

  @override
  State<CreateTripPage> createState() => _CreateTripPageState();
}

class _CreateTripPageState extends State<CreateTripPage> {
  final _nameController = TextEditingController();
  final _destinationController = TextEditingController();
  final _budgetController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _startDate;
  late DateTime _endDate;
  String _selectedCover = 'sunset';
  String _baseCurrency = 'MYR';
  bool _isSaving = false;

  // The base currency is locked once money has been spent (spec section 9).
  bool get _currencyLocked => (widget.trip?.totalSpentCents ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    final today = DateTime.now();
    _startDate = DateTime(today.year, today.month, today.day);
    _endDate = _startDate.add(const Duration(days: 3));

    // If a trip was passed in, we're editing — pre-fill everything.
    final t = widget.trip;
    if (t != null) {
      _nameController.text = t.tripName;
      _destinationController.text = t.destination;
      _budgetController.text = formatCentsPlain(t.budgetCents).replaceAll(',', '');
      _notesController.text = t.description ?? '';
      _selectedCover = t.cover;
      _baseCurrency = t.baseCurrency;

      final start = DateTime.tryParse(t.startDate ?? '');
      if (start != null) _startDate = start;
      final end = DateTime.tryParse(t.endDate ?? '');
      if (end != null) _endDate = end;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _destinationController.dispose();
    _budgetController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String _formatDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  Future<void> _pickDate({required bool isStart}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isStart ? _startDate : _endDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (picked != null) {
      setState(() {
        if (isStart) {
          _startDate = picked;
          // Keep end on/after start so the range stays valid.
          if (_endDate.isBefore(_startDate)) _endDate = _startDate;
        } else {
          _endDate = picked;
        }
      });
    }
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty ||
        _destinationController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a trip name and destination.'),
        ),
      );
      return;
    }

    // End date must not be before start date.
    if (_endDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('End date must be on or after the start date.')),
      );
      return;
    }

    final budgetCents = parseToCents(_budgetController.text);
    if (budgetCents == null || budgetCents < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid budget.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final notes = _notesController.text.trim();
      if (widget.trip == null) {
        // CREATE mode: the trip and the owner's member document in one batch.
        await TripService.createTrip(
          name: _nameController.text.trim(),
          destination: _destinationController.text.trim(),
          startDate: _formatDate(_startDate),
          endDate: _formatDate(_endDate),
          budgetCents: budgetCents,
          baseCurrency: _baseCurrency,
          description: notes.isEmpty ? null : notes,
          cover: _selectedCover,
        );
      } else {
        // EDIT mode
        await TripService.updateTrip(
          id: widget.trip!.id,
          name: _nameController.text.trim(),
          destination: _destinationController.text.trim(),
          startDate: _formatDate(_startDate),
          endDate: _formatDate(_endDate),
          budgetCents: budgetCents,
          baseCurrency: _currencyLocked ? null : _baseCurrency,
          description: notes.isEmpty ? null : notes,
          cover: _selectedCover,
        );
      }
      if (!mounted) return;
      Navigator.pop(context, true); // true = saved, list/page should refresh
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.trip != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Trip' : 'Create Trip'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Trip cover'),
            _buildCoverPicker(),
            const SizedBox(height: 20),

            _label('Trip name'),
            TextField(
              controller: _nameController,
              decoration: _dec('e.g. Bali Getaway'),
            ),
            const SizedBox(height: 20),

            _label('Destination'),
            TextField(
              controller: _destinationController,
              decoration: _dec('City, Country'),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Start date'),
                      InkWell(
                        onTap: () => _pickDate(isStart: true),
                        child: InputDecorator(
                          decoration: _dec(''),
                          child: Text(_formatDate(_startDate)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('End date'),
                      InkWell(
                        onTap: () => _pickDate(isStart: false),
                        child: InputDecorator(
                          decoration: _dec(''),
                          child: Text(_formatDate(_endDate)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Total budget (${currencyLabel(_baseCurrency)})'),
                      TextField(
                        controller: _budgetController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: _dec('4000'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('Base currency'),
                      DropdownButtonFormField<String>(
                        initialValue: _baseCurrency,
                        isExpanded: true,
                        decoration: _dec(''),
                        items: kSupportedCurrencies
                            .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                            .toList(),
                        onChanged: _currencyLocked
                            ? null
                            : (c) => setState(() => _baseCurrency = c ?? 'MYR'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_currencyLocked)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'The currency cannot be changed after the first expense.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ),
            const SizedBox(height: 20),

            _label('Notes'),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: _dec('Anything to remember...'),
            ),
            const SizedBox(height: 30),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF5B5BD6),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        isEditing ? 'Save changes' : 'Create trip',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverPicker() {
    return SizedBox(
      height: 110, // a bit taller to fit the label
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: TripCovers.options.map((cover) {
          final selected = cover == _selectedCover;
          return GestureDetector(
            onTap: () => setState(() => _selectedCover = cover),
            child:
                // The image swatch
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    height: 70,
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF5B5BD6)
                            : Colors.transparent,
                        width: 3,
                      ),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(11),
                      child: Image.asset(
                        TripCovers.imageFor(cover),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                ),
          );
        }).toList(),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );

  InputDecoration _dec(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
}