import 'package:flutter/material.dart';
import '../../models/activity.dart';
import '../../services/itinerary_service.dart';

class ActivityFormPage extends StatefulWidget {
  final int tripId;
  final Activity? activity; // null = Add mode; provided = Edit mode

  const ActivityFormPage({super.key, required this.tripId, this.activity});

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _selectedDate = DateTime(2026, 6, 14);
  TimeOfDay _selectedTime = const TimeOfDay(hour: 8, minute: 0);
  String _selectedCategory = 'Activities';
  bool _isSaving = false;

  final _categories = [
    'Lodging',
    'Food',
    'Transport',
    'Activities',
    'Shopping',
  ];

  @override
  void initState() {
    super.initState();
    // If an activity was passed in, we're editing — pre-fill everything.
    final a = widget.activity;
    if (a != null) {
      _nameController.text = a.name;
      _locationController.text = a.location ?? '';
      _notesController.text = a.notes ?? '';
      _selectedCategory = a.category;

      // Parse the stored date string 'YYYY-MM-DD' back into a DateTime.
      final dateParts = a.activityDate.split('-');
      if (dateParts.length == 3) {
        _selectedDate = DateTime(
          int.parse(dateParts[0]),
          int.parse(dateParts[1]),
          int.parse(dateParts[2]),
        );
      }

      // Parse the stored time 'HH:MM:SS' back into a TimeOfDay.
      if (a.startTime != null && a.startTime!.length >= 5) {
        final timeParts = a.startTime!.split(':');
        _selectedTime = TimeOfDay(
          hour: int.parse(timeParts[0]),
          minute: int.parse(timeParts[1]),
        );
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Turns DateTime -> 'YYYY-MM-DD' for the API.
  String _formatDate(DateTime d) {
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  // Turns TimeOfDay -> 'HH:MM' for the API.
  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime,
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  Future<void> _save() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an activity name.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      if (widget.activity == null) {
        // ADD mode — create a new activity.
        await ItineraryService.addActivity(
          tripId: widget.tripId,
          createdBy: 1, // TODO: use logged-in user id when auth exists (Maya=1)
          activity: _nameController.text.trim(),
          activityDate: _formatDate(_selectedDate),
          startTime: _formatTime(_selectedTime),
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          category: _selectedCategory,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
      } else {
        // EDIT mode — update the existing activity.
        await ItineraryService.updateActivity(
          id: widget.activity!.id,
          activity: _nameController.text.trim(),
          activityDate: _formatDate(_selectedDate),
          startTime: _formatTime(_selectedTime),
          location: _locationController.text.trim().isEmpty
              ? null
              : _locationController.text.trim(),
          category: _selectedCategory,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true); // true = "something was saved"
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
    final isEditing = widget.activity != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.activity == null ? 'Add Activity' : 'Edit Activity'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _label('Activity name'),
            TextField(
              controller: _nameController,
              decoration: _inputDecoration('e.g. Sunrise Hike'),
            ),
            const SizedBox(height: 20),

            _label('Date'),
            InkWell(
              onTap: _pickDate,
              child: InputDecorator(
                decoration: _inputDecoration(''),
                child: Text(_formatDate(_selectedDate)),
              ),
            ),
            const SizedBox(height: 20),

            _label('Time'),
            InkWell(
              onTap: _pickTime,
              child: InputDecorator(
                decoration: _inputDecoration(''),
                child: Text(_formatTime(_selectedTime)),
              ),
            ),
            const SizedBox(height: 20),

            _label('Location'),
            TextField(
              controller: _locationController,
              decoration: _inputDecoration('Where is it?'),
            ),
            const SizedBox(height: 20),

            _label('Category'),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _categories.map((cat) {
                final selected = cat == _selectedCategory;
                return ChoiceChip(
                  label: Text(cat),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                  selectedColor: const Color(0xFF5B5BD6),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.black87,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),

            _label('Notes'),
            TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: _inputDecoration('Optional details...'),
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
                        widget.activity == null
                            ? 'Add activity'
                            : 'Save activity',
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

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );

  InputDecoration _inputDecoration(String hint) => InputDecoration(
    hintText: hint,
    filled: true,
    fillColor: Colors.white,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide.none,
    ),
  );
}
