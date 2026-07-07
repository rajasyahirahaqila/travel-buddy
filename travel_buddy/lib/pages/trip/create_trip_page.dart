import 'package:flutter/material.dart';
import '../../services/trip_service.dart';
import '../../utils/trip_covers.dart';

class CreateTripPage extends StatefulWidget {
  const CreateTripPage({super.key});

  @override
  State<CreateTripPage> createState() => _CreateTripPageState();
}

class _CreateTripPageState extends State<CreateTripPage> {
  final _nameController = TextEditingController();
  final _destinationController = TextEditingController();
  final _budgetController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _startDate = DateTime(2026, 6, 14);
  DateTime _endDate = DateTime(2026, 6, 22);
  String _selectedCover = 'sunset';
  bool _isSaving = false;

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

    setState(() => _isSaving = true);
    try {
      await TripService.createTrip(
        creatorId: 1, // TODO: logged-in user when auth exists (Maya=1)
        tripName: _nameController.text.trim(),
        destination: _destinationController.text.trim(),
        startDate: _formatDate(_startDate),
        endDate: _formatDate(_endDate),
        budget: double.tryParse(_budgetController.text.trim()) ?? 0,
        description: _notesController.text.trim().isEmpty
            ? null
            : _notesController.text.trim(),
        cover: _selectedCover,
      );
      if (!mounted) return;
      Navigator.pop(context, true); // true = created, list should refresh
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to create: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Trip'),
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

            _label('Total budget (RM)'),
            TextField(
              controller: _budgetController,
              keyboardType: TextInputType.number,
              decoration: _dec('4000'),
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
                    : const Text(
                        'Create trip',
                        style: TextStyle(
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
