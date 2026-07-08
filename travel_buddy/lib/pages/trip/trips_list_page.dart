import 'package:flutter/material.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';
import '../../utils/trip_covers.dart';
import 'trip_page.dart';
import 'create_trip_page.dart';

class TripsListPage extends StatefulWidget {
  const TripsListPage({super.key});

  @override
  State<TripsListPage> createState() => _TripsListPageState();
}

class _TripsListPageState extends State<TripsListPage> {
  List<Trip> trips = [];
  bool isLoading = true;
  String? errorMessage;
  String _filter = 'Upcoming';

  @override
  void initState() {
    super.initState();
    loadTrips();
  }

  Future<void> loadTrips() async {
    try {
      final data = await TripService.getTrips();
      setState(() {
        trips = data;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  List<Trip> get _filteredTrips {
    final now = DateTime.now();
    if (_filter == 'All') return trips;

    return trips.where((t) {
      final end = DateTime.tryParse(t.endDate ?? '');
      if (end == null) return _filter == 'Upcoming';
      if (_filter == 'Upcoming') return end.isAfter(now);
      return end.isBefore(now);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: const Color(0xFF5B5BD6),
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text('New Trip', style: TextStyle(color: Colors.white)),
        onPressed: () async {
          final created = await Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CreateTripPage()),
          );
          if (created == true) {
            loadTrips();
          }
        },
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? Center(child: Text('Error: $errorMessage'))
            : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final filtered = _filteredTrips;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const Text(
          'My Trips',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          '${trips.length} trips',
          style: const TextStyle(color: Colors.grey, fontSize: 15),
        ),
        const SizedBox(height: 20),
        _buildFilterTabs(),
        const SizedBox(height: 20),
        if (filtered.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 40),
            child: Center(
              child: Text(
                'No $_filter trips.',
                style: const TextStyle(color: Colors.grey),
              ),
            ),
          )
        else
          ...filtered.map(_buildTripCard),
      ],
    );
  }

  Widget _buildFilterTabs() {
    final tabs = ['Upcoming', 'Past', 'All'];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF1F5),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: tabs.map((tab) {
          final selected = tab == _filter;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _filter = tab),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  tab,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.black : Colors.grey,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildTripCard(Trip trip) {
    final usedFraction = trip.budget > 0
        ? (trip.totalSpent / trip.budget).clamp(0.0, 1.0)
        : 0.0;

    return GestureDetector(
      onTap: () async {
        final changed = await Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => TripPage(tripId: trip.id)),
        );
        if (changed == true) {
          loadTrips();
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
              child: Stack(
                children: [
                  // The cover photo
                  Positioned.fill(
                    child: Image.asset(
                      TripCovers.imageFor(trip.cover),
                      fit: BoxFit.cover,
                    ),
                  ),
                  // Dark scrim so white text is readable on any photo
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.15),
                            Colors.black.withValues(alpha: 0.55),
                          ],
                        ),
                      ),
                    ),
                  ),
                  // The text
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          trip.tripName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(
                              Icons.location_on,
                              color: Colors.white70,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              trip.destination,
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${trip.startDate ?? ""} – ${trip.endDate ?? ""}',
                        style: const TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        'RM ${trip.totalSpent.toStringAsFixed(0)} / ${trip.budget.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: usedFraction.toDouble(),
                      minHeight: 8,
                      backgroundColor: const Color(0xFFEFF1F5),
                      valueColor: const AlwaysStoppedAnimation(
                        Color(0xFF5B5BD6),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
