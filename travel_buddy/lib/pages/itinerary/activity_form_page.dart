import 'package:flutter/material.dart';
import '../../models/activity.dart';
import '../../services/itinerary_service.dart';

class ActivityFormPage extends StatefulWidget {
  final String tripId;
  final Activity? activity; // null = Add mode; provided = Edit mode
  final String tripStartDate; // 'YYYY-MM-DD'
  final String tripEndDate; // 'YYYY-MM-DD'

  const ActivityFormPage({
    super.key,
    required this.tripId,
    this.activity,
    required this.tripStartDate,
    required this.tripEndDate,
  });

  @override
  State<ActivityFormPage> createState() => _ActivityFormPageState();
}

class _ActivityFormPageState extends State<ActivityFormPage> {
  final _nameController = TextEditingController();
  final _locationController = TextEditingController();
  final _notesController = TextEditingController();

  late final DateTime _tripStart;
  late final DateTime _tripEnd;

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

    // Trip date range — activities must fall within this window.
    _tripStart = _parseDate(widget.tripStartDate);
    _tripEnd = _parseDate(widget.tripEndDate);
    _selectedDate =
        _tripStart; // default new activities to the trip's first day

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

      // Parse the stored time 'HH:mm' back into a TimeOfDay.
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

  // Parse 'YYYY-MM-DD' into a DateTime; falls back to today if malformed.
  DateTime _parseDate(String s) {
    final p = s.split('-');
    if (p.length != 3) return DateTime.now();
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  // Turns TimeOfDay -> 'HH:MM' for the API.
  String _formatTime(TimeOfDay t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  Future<void> _pickDate() async {
    // Make sure the initial date sits inside the allowed range,
    // otherwise showDatePicker throws.
    DateTime initial = _selectedDate;
    if (initial.isBefore(_tripStart)) initial = _tripStart;
    if (initial.isAfter(_tripEnd)) initial = _tripEnd;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: _tripStart, // can't pick before the trip starts
      lastDate: _tripEnd, // can't pick after the trip ends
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
          tripId: widget.tripId,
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

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete activity?'),
        content: Text('Remove "${widget.activity!.name}" from the itinerary?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _isSaving = true);
    try {
      await ItineraryService.deleteActivity(widget.tripId, widget.activity!.id);
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.activity == null ? 'Add Activity' : 'Edit Activity'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          if (widget.activity != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: 'Delete activity',
              onPressed: _isSaving ? null : _delete,
            ),
        ],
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
