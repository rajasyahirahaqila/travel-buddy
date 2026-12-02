import 'package:flutter/material.dart';

import '../../models/expense.dart';
import '../../models/trip.dart';
import '../../services/auth_service.dart';
import '../../services/expense_service.dart';
import '../../services/trip_service.dart';
import '../../utils/money.dart';
import '../../widgets/trip_cover_image.dart';

import '../expenses/expense_screen.dart';
import '../itinerary/itinerary_page.dart';
import '../members/members_page.dart';
import '../settle/settle_up_page.dart';
import 'create_trip_page.dart';

class TripPage extends StatefulWidget {
  final String tripId;

  const TripPage({super.key, required this.tripId});

  @override
  State<TripPage> createState() => _TripPageState();
}

class _TripPageState extends State<TripPage> {
  // Live trip document and its expenses (for the count).
  late final Stream<Trip?> _tripStream = TripService.streamTrip(widget.tripId);
  late final Stream<List<Expense>> _expensesStream =
      ExpenseService.streamExpenses(widget.tripId);
  Trip? trip;
  bool _deleting = false;

  bool get _isOwner => trip?.isOwner(AuthService.currentUid) ?? false;

  Future<void> _editTrip() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateTripPage(trip: trip), // pass trip = Edit mode
      ),
    );
    // No reload needed: the trip stream updates the page.
  }

  Future<void> _deleteTrip() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete trip?'),
        content: const Text(
          'This will permanently delete this trip along with all its '
          'expenses, members, and itinerary activities. This cannot be undone.',
        ),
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

    setState(() => _deleting = true);
    try {
      await TripService.deleteTrip(trip!.id);
      if (!mounted) return;
      Navigator.pop(context, true); // leave the trip page
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to delete: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<Trip?>(
        stream: _tripStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('Error: ${snapshot.error}'),
              ),
            );
          }
          if (snapshot.connectionState == ConnectionState.waiting || _deleting) {
            return const Center(child: CircularProgressIndicator());
          }
          trip = snapshot.data;
          return buildBody();
        },
      ),
    );
  }

  Widget buildBody() {
    if (trip == null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('This trip is no longer available.'),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go back'),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildHeader(),

        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildStatsRow(),

              const SizedBox(height: 20),

              _buildBudgetCard(),

              const SizedBox(height: 20),

              _navCard(
                icon: Icons.calendar_today,
                iconBg: const Color(0xFFFFF3E0),
                iconColor: Colors.orange,
                title: 'Itinerary',
                subtitle: 'View activities',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) {
                        return ItineraryPage(
                          tripId: trip!.id,
                          tripStartDate: trip!.startDate ?? '',
                          tripEndDate: trip!.endDate ?? '',
                        );
                      },
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              StreamBuilder<List<Expense>>(
                stream: _expensesStream,
                builder: (context, snap) {
                  final count = snap.data?.length;
                  return _navCard(
                    icon: Icons.account_balance_wallet,
                    iconBg: const Color(0xFFE7F7EF),
                    iconColor: const Color(0xFF22C58B),
                    title: 'Expenses',
                    subtitle: count == null ? 'View expenses' : '$count expenses',
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) {
                            return ExpenseScreen(initialTripId: trip!.id);
                          },
                        ),
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 12),

              _navCard(
                icon: Icons.people,
                iconBg: const Color(0xFFEDEBFF),
                iconColor: const Color(0xFF5B5BD6),
                title: 'Members',
                subtitle: '${trip!.memberCount} people',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) {
                        return MembersPage(tripId: trip!.id, ownerId: trip!.createdBy);
                      },
                    ),
                  );
                },
              ),

              const SizedBox(height: 12),

              _navCard(
                icon: Icons.handshake_outlined,
                iconBg: const Color(0xFFFDECEC),
                iconColor: const Color(0xFFE5484D),
                title: 'Settle Up',
                subtitle: 'Who owes whom',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => SettleUpPage(tripId: trip!.id, tripName: trip!.name),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return SizedBox(
      height: 280,
      child: Stack(
        children: [
          Positioned.fill(
            child: TripCoverImage(trip: trip!),
          ),

          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.1),
                    Colors.black.withValues(alpha: 0.6),
                  ],
                ),
              ),
            ),
          ),

          Positioned(
            top: 50,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  backgroundColor: Colors.white.withValues(alpha: 0.3),
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
                if (_isOwner) Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      child: IconButton(
                        icon: const Icon(Icons.edit, color: Colors.white),
                        onPressed: _editTrip,
                      ),
                    ),
                    const SizedBox(width: 8),
                    CircleAvatar(
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      child: IconButton(
                        icon: const Icon(Icons.delete, color: Colors.white),
                        onPressed: _deleteTrip,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Positioned(
            left: 20,
            bottom: 24,
            right: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip!.tripName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 4),

                Row(
                  children: [
                    const Icon(
                      Icons.location_on,
                      color: Colors.white,
                      size: 18,
                    ),

                    const SizedBox(width: 4),

                    Text(
                      trip!.destination,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    int nights = 0;

    final start = DateTime.tryParse(trip!.startDate ?? '');

    final end = DateTime.tryParse(trip!.endDate ?? '');

    if (start != null && end != null) {
      nights = end.difference(start).inDays;
    }

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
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
      child: Row(
        children: [
          _stat(Icons.calendar_today, _dateRange(), 'Dates'),

          _statDivider(),

          _stat(Icons.nightlight_round, '$nights', 'Nights'),

          _statDivider(),

          _stat(Icons.people, '${trip!.memberCount}', 'Members'),
        ],
      ),
    );
  }

  String _dateRange() {
    final start = trip!.startDate ?? '';
    final end = trip!.endDate ?? '';

    if (start.length >= 10 && end.length >= 10) {
      return '${start.substring(5)} – ${end.substring(8)}';
    }

    return '$start – $end';
  }

  Widget _stat(IconData icon, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Icon(icon, color: const Color(0xFF5B5BD6), size: 22),

          const SizedBox(height: 8),

          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
          ),

          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

  Widget _statDivider() {
    return Container(width: 1, height: 40, color: const Color(0xFFEFF1F5));
  }

  Widget _buildBudgetCard() {
    // Calculated on the device so an edited budget shows correctly at once.
    final double usedFraction = trip!.usedFraction;
    final int usedPercent = trip!.usedPercent;

    final (statusText, statusFg, statusBg) = usedFraction >= 1
        ? ('! Over budget', Colors.red, const Color(0xFFFDECEC))
        : usedFraction >= 0.8
            ? ('! Near limit', const Color(0xFFB8860B), const Color(0xFFFFF3D6))
            : ('✓ On track', const Color(0xFF22C58B), const Color(0xFFE7F7EF));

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
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    color: statusFg,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Row(
            children: [
              _budgetStat('Budget', trip!.budgetCents, Colors.black87),

              _budgetStat('Spent', trip!.totalSpentCents, const Color(0xFF5B5BD6)),

              _budgetStat('Left', trip!.remainingCents, const Color(0xFF22C58B)),
            ],
          ),

          const SizedBox(height: 16),

          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: usedFraction.clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: const Color(0xFFEFF1F5),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF5B5BD6),
              ),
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

  Widget _budgetStat(String label, int cents, Color amountColor) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 13)),

          const SizedBox(height: 4),

          Text(
            formatMoney(cents, trip!.baseCurrency, decimals: false),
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