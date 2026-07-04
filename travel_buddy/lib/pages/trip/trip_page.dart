import 'package:flutter/material.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';
import '../../main.dart';

class TripPage extends StatefulWidget {
  const TripPage({super.key});

  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  Trip? trip;
  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    loadTrip();
  }

  Future<void> loadTrip() async {
    try {
      final trips = await TripService.getTrips();

      setState(() {
        // For now, show the first trip. Later we'll pass a specific trip id.
        trip = trips.isNotEmpty ? trips.first : null;
        isLoading = false;
      });
    } catch (e) {
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Trip')),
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

    if (trip == null) {
      return const Center(child: Text('No trip found.'));
    }

    // Minimal display — just proving the data arrived.
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            trip!.tripName,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            trip!.destination,
            style: const TextStyle(fontSize: 16, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          _buildBudgetCard(),

          const SizedBox(height: 20),
          _navCard(
            icon: Icons.calendar_today,
            iconBg: const Color(0xFFFFF3E0),
            iconColor: Colors.orange,
            title: 'Itinerary',
            subtitle: 'View activities',
            onTap: () {
              // TODO: navigate to Itinerary page (your next module)
            },
          ),

          const SizedBox(height: 12),
          _navCard(
            icon: Icons.account_balance_wallet,
            iconBg: const Color(0xFFE7F7EF),
            iconColor: const Color(0xFF22C58B),
            title: 'Expenses',
            subtitle: '${trip!.expenseCount} expenses',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => Scaffold(
                    appBar: AppBar(
                      title: const Text('Expenses'),
                      backgroundColor: const Color(0xFFF7F9FC),
                      foregroundColor: Colors.black,
                      elevation: 0,
                    ),
                    body: const ExpenseScreen(),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
          _navCard(
            icon: Icons.people,
            iconBg: const Color(0xFFEDEBFF),
            iconColor: const Color(0xFF5B5BD6),
            title: 'Members',
            subtitle: 'View travellers',
            onTap: () {
              // TODO: navigate to Members page (your next module)
            },
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetCard() {
    // Fraction of budget used (0.0–1.0). Guard against divide-by-zero
    // in case a trip has no budget set.
    final double usedFraction =
        trip!.budget > 0 ? (trip!.totalSpent / trip!.budget) : 0;
    final int usedPercent = (usedFraction * 100).round();

    return Container(
      padding: const EdgeInsets.all(20),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Budget status',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE7F7EF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  '✓ On track',
                  style: TextStyle(
                    color: Color(0xFF22C58B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _budgetStat('Budget', trip!.budget, Colors.black87),
              _budgetStat('Spent', trip!.totalSpent, const Color(0xFF5B5BD6)),
              _budgetStat('Left', trip!.remaining, const Color(0xFF22C58B)),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: usedFraction.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: const Color(0xFFEFF1F5),
              valueColor:
                  const AlwaysStoppedAnimation(Color(0xFF5B5BD6)),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$usedPercent% of budget used',
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // One stat column (label on top, amount below).
  Widget _budgetStat(String label, double amount, Color amountColor) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 4),
          Text(
            'RM ${amount.toStringAsFixed(0)}',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: amountColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _navCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 16),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
            const Spacer(),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
      ),
    );
  }
}