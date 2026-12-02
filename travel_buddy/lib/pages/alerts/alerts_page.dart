import 'package:flutter/material.dart';
import '../../models/trip.dart';
import '../../services/trip_service.dart';
import '../../utils/money.dart';
import '../../services/invitation_service.dart';

class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  List<Trip> _trips = [];
  List<PendingInvitation> _invitations = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final trips = await TripService.streamMyTrips().first;
      final invitations = await InvitationService.getMyInvitations();
      if (!mounted) return;
      setState(() {
        _trips = trips;
        _invitations = invitations;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Could not load alerts. Pull down to retry.';
        _isLoading = false;
      });
    }
  }

  Future<void> _respondToInvitation(PendingInvitation invite, String action) async {
    final success = await InvitationService.respond(invite.id, action);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            action == 'accept'
                ? 'Joined "${invite.tripName}"! 🎉'
                : 'Invitation declined.',
          ),
        ),
      );
      _loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong. Try again.')),
      );
    }
  }

  // Trips where spending has passed 80% of budget.
  List<Trip> get _budgetWarnings {
    return _trips.where((trip) {
      return trip.budgetCents > 0 && trip.usedFraction >= 0.8;
    }).toList();
  }

  // Trips starting within the next 7 days (not yet started).
  List<Trip> get _upcomingReminders {
    final now = DateTime.now();
    return _trips.where((trip) {
      if (trip.startDate == null) return false;
      final start = DateTime.tryParse(trip.startDate!);
      if (start == null) return false;
      final daysUntil = start.difference(now).inDays;
      return daysUntil >= 0 && daysUntil <= 7;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final budgetWarnings = _budgetWarnings;
    final reminders = _upcomingReminders;
    final hasAnyAlerts = budgetWarnings.isNotEmpty ||
        reminders.isNotEmpty ||
        _invitations.isNotEmpty;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Alerts'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
          onRefresh: _loadData,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(color: Colors.red.shade700),
                  ),
                ),

              if (!hasAnyAlerts && _errorMessage == null)
                _buildEmptyState(),

              if (_invitations.isNotEmpty) ...[
                _sectionTitle('Trip Invitations', Icons.mail_outline),
                const SizedBox(height: 10),
                ..._invitations.map(_buildInvitationCard),
                const SizedBox(height: 20),
              ],

              if (budgetWarnings.isNotEmpty) ...[
                _sectionTitle('Budget Warnings', Icons.warning_amber_rounded),
                const SizedBox(height: 10),
                ...budgetWarnings.map(_buildBudgetWarningCard),
                const SizedBox(height: 20),
              ],

              if (reminders.isNotEmpty) ...[
                _sectionTitle('Upcoming Trips', Icons.event_available),
                const SizedBox(height: 10),
                ...reminders.map(_buildReminderCard),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF5B5BD6)),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildInvitationCard(PendingInvitation invite) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFD9D4F7)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFEDE9FE),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.mail_outline, color: Color(0xFF5B5BD6)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invite.tripName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${invite.inviterName} invited you to join this trip',
                      style: const TextStyle(color: Colors.grey, fontSize: 12.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _respondToInvitation(invite, 'accept'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5B5BD6),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Accept',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _respondToInvitation(invite, 'decline'),
                  style: OutlinedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text('Decline'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBudgetWarningCard(Trip trip) {
    final percent = trip.usedPercent;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFFE1A8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3D6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.warning_amber_rounded,
              color: Color(0xFFB8860B),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.tripName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  '$percent% of budget used (${formatMoney(trip.totalSpentCents, trip.baseCurrency, decimals: false)} / ${formatMoney(trip.budgetCents, trip.baseCurrency, decimals: false)})',
                  style: const TextStyle(color: Colors.grey, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReminderCard(Trip trip) {
    final start = DateTime.tryParse(trip.startDate!);
    final daysUntil = start != null
        ? start.difference(DateTime.now()).inDays
        : 0;
    final label = daysUntil == 0
        ? 'Starts today!'
        : daysUntil == 1
        ? 'Starts tomorrow'
        : 'Starts in $daysUntil days';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE9FE),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.event_available,
              color: Color(0xFF5B5BD6),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trip.tripName,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(color: Colors.grey, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          Icon(Icons.notifications_none, size: 56, color: Colors.grey.shade300),
          const SizedBox(height: 12),
          Text(
            'No alerts right now',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
          ),
        ],
      ),
    );
  }
}