import 'package:flutter/material.dart';
import '../../models/activity.dart';
import '../../services/itinerary_service.dart';
import 'activity_form_page.dart';

class ItineraryPage extends StatefulWidget {
  final int tripId;
  final String tripStartDate; // 'YYYY-MM-DD'
  final String tripEndDate; // 'YYYY-MM-DD'

  const ItineraryPage({
    super.key,
    required this.tripId,
    required this.tripStartDate,
    required this.tripEndDate,
  });

  @override
  State<ItineraryPage> createState() => _ItineraryPageState();
}

class _ItineraryPageState extends State<ItineraryPage> {
  List<Activity> activities = [];
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadActivities();
  }

  Future<void> loadActivities() async {
    try {
      final data = await ItineraryService.getActivities(widget.tripId);
      setState(() {
        activities = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  // Groups the flat, date-ordered activity list into a map of
  // date -> list of activities for that date. Because the backend
  // already sorts by date then time, insertion order is correct.
  Map<String, List<Activity>> _groupByDate() {
    final Map<String, List<Activity>> grouped = {};
    for (final a in activities) {
      grouped.putIfAbsent(a.activityDate, () => []).add(a);
    }
    return grouped;
  }

  // Picks an icon and colour for each category (drives the timeline dots).
  (IconData, Color) _categoryStyle(String category) {
    switch (category) {
      case 'Lodging':
        return (Icons.hotel, const Color(0xFF5B8DEF));
      case 'Food':
        return (Icons.restaurant, const Color(0xFFF5A623));
      case 'Transport':
        return (Icons.directions_car, const Color(0xFF22C58B));
      case 'Shopping':
        return (Icons.shopping_bag, const Color(0xFFE85C9A));
      case 'Activities':
      default:
        return (Icons.local_activity, const Color(0xFF8B7CF6));
    }
  }

  // Formats 'HH:MM:SS' (or null) down to 'HH:MM' for display.
  String _formatTime(String? time) {
    if (time == null || time.length < 5) return '';
    return time.substring(0, 5);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Itinerary'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5B5BD6),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text(
          'Add Activity',
          style: TextStyle(color: Colors.white),
        ),
        onPressed: () async {
          final saved = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => ActivityFormPage(
                tripId: widget.tripId,
                tripStartDate: widget.tripStartDate,
                tripEndDate: widget.tripEndDate,
              ),
            ),
          );
          // If the form saved something, reload the timeline.
          if (saved == true) {
            loadActivities();
          }
        },
      ),
      body: buildBody(),
    );
  }

  Widget buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Error: $errorMessage'),
        ),
      );
    }
    if (activities.isEmpty) {
      return const Center(child: Text('No activities yet.'));
    }

    final grouped = _groupByDate();
    final dates = grouped.keys.toList(); // already in date order

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: dates.length,
      itemBuilder: (context, dayIndex) {
        final date = dates[dayIndex];
        final dayActivities = grouped[date]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Day header
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1E2230),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      date,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Day ${dayIndex + 1}',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
            // Activities for this day
            ...dayActivities.map((a) {
              final (icon, color) = _categoryStyle(a.category);
              return Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ListTile(
                  onTap: () async {
                    final saved = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => ActivityFormPage(
                          tripId: widget.tripId,
                          activity: a, // pass the activity = Edit mode
                          tripStartDate: widget.tripStartDate,
                          tripEndDate: widget.tripEndDate,
                        ),
                      ),
                    );
                    if (saved == true) loadActivities();
                  },
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color, size: 22),
                  ),
                  title: Text(
                    a.name,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text(a.location ?? ''),
                  trailing: Text(
                    _formatTime(a.startTime),
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Colors.black54,
                    ),
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}