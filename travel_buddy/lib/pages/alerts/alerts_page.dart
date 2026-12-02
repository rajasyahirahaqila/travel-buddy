import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../../models/app_alert.dart';
import '../../models/trip.dart';
import '../../services/alert_service.dart';
import '../../services/auth_service.dart';
import '../../services/trip_service.dart';

// Live alerts from users/{uid}/alerts (written by the Travel Buddy API),
// plus reminders for trips starting soon.
class AlertsPage extends StatefulWidget {
  const AlertsPage({super.key});

  @override
  State<AlertsPage> createState() => _AlertsPageState();
}

class _AlertsPageState extends State<AlertsPage> {
  late final Stream<List<AppAlert>> _alertsStream = AlertService.streamAlerts();
  late final Stream<List<Trip>> _tripsStream = TripService.streamMyTrips();

  // Invitation tokens that are still pending (so Accept/Decline stay
  // available after the alert has been opened).
  late final Stream<Set<String>> _pendingTokens = _pendingInviteTokens();

  final Set<String> _busyTokens = {};

  static Stream<Set<String>> _pendingInviteTokens() {
    final email = AuthService.firebaseUser?.email?.toLowerCase();
    if (email == null) return Stream.value(const {});
    return FirebaseFirestore.instance
        .collection('invitations')
        .where('inviteEmail', isEqualTo: email)
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map((s) => s.docs.map((d) => d.data()['token'] as String).toSet());
  }

  Future<void> _respond(AppAlert alert, bool accept) async {
    final token = alert.inviteToken;
    if (token == null) return;
    setState(() => _busyTokens.add(token));
    try {
      if (accept) {
        await AlertService.acceptInvitation(token);
      } else {
        await AlertService.declineInvitation(token);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(accept ? 'You joined the trip! 🎉' : 'Invitation declined.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busyTokens.remove(token));
    }
  }

  // Trips starting within the next 7 days (not yet started).
  List<Trip> _upcoming(List<Trip> trips) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return trips.where((trip) {
      final start = DateTime.tryParse(trip.startDate ?? '');
      if (start == null) return false;
      final days = start.difference(today).inDays;
      return days >= 0 && days <= 7;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Alerts'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
        actions: [
          StreamBuilder<List<AppAlert>>(
            stream: _alertsStream,
            builder: (context, snap) {
              final alerts = snap.data ?? const <AppAlert>[];
              if (!alerts.any((a) => !a.isRead)) return const SizedBox.shrink();
              return TextButton(
                onPressed: () => AlertService.markAllRead(alerts),
                child: const Text('Mark all read'),
              );
            },
          ),
        ],
      ),
      body: SafeArea(
        child: StreamBuilder<List<AppAlert>>(
          stream: _alertsStream,
          builder: (context, alertSnap) => StreamBuilder<Set<String>>(
            stream: _pendingTokens,
            builder: (context, pendingSnap) => StreamBuilder<List<Trip>>(
              stream: _tripsStream,
              builder: (context, tripSnap) {
                if (alertSnap.hasError) {
                  return Center(child: Text('Could not load alerts: ${alertSnap.error}'));
                }
                if (!alertSnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                return _buildList(
                  alertSnap.data!,
                  pendingSnap.data ?? const {},
                  _upcoming(tripSnap.data ?? const []),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildList(List<AppAlert> alerts, Set<String> pending, List<Trip> reminders) {
    final invitations = alerts.where((a) => a.isInvitation).toList();
    final budget = alerts.where((a) => a.isBudget).toList();
    final activity = alerts.where((a) => a.type == 'new_expense').toList();
    final empty = alerts.isEmpty && reminders.isEmpty;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (empty) _buildEmptyState(),
        if (invitations.isNotEmpty) ...[
          _sectionTitle('Trip Invitations', Icons.mail_outline),
          const SizedBox(height: 10),
          ...invitations.map((a) => _buildInvitationCard(a, pending.contains(a.inviteToken))),
          const SizedBox(height: 20),
        ],
        if (budget.isNotEmpty) ...[
          _sectionTitle('Budget Warnings', Icons.warning_amber_rounded),
          const SizedBox(height: 10),
          ...budget.map(_buildBudgetCard),
          const SizedBox(height: 20),
        ],
        if (reminders.isNotEmpty) ...[
          _sectionTitle('Upcoming Trips', Icons.event_available),
          const SizedBox(height: 10),
          ...reminders.map(_buildReminderCard),
          const SizedBox(height: 20),
        ],
        if (activity.isNotEmpty) ...[
          _sectionTitle('Trip Activity', Icons.receipt_long),
          const SizedBox(height: 10),
          ...activity.map(_buildActivityCard),
        ],
      ],
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 18, color: const Color(0xFF5B5BD6)),
        const SizedBox(width: 6),
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ],
    );
  }

  String _ago(DateTime? t) {
    if (t == null) return 'just now';
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'just now';
    if (d.inMinutes < 60) return '${d.inMinutes} min ago';
    if (d.inHours < 24) return '${d.inHours} h ago';
    return '${d.inDays} d ago';
  }

  // Shared card: tapping it marks the alert as read.
  Widget _card({
    required AppAlert alert,
    required Color border,
    required Color iconBg,
    required Color iconFg,
    required IconData icon,
    Widget? footer,
  }) {
    return GestureDetector(
      onTap: alert.isRead ? null : () => AlertService.markRead(alert.id),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: border),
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
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: iconBg, borderRadius: BorderRadius.circular(12)),
                  child: Icon(icon, color: iconFg),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        alert.title,
                        style: TextStyle(
                          fontWeight: alert.isRead ? FontWeight.w600 : FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(alert.body, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(_ago(alert.createdAt), style: const TextStyle(color: Colors.grey, fontSize: 11)),
                    ],
                  ),
                ),
                if (!alert.isRead)
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(left: 6, top: 4),
                    decoration: const BoxDecoration(color: Color(0xFF5B5BD6), shape: BoxShape.circle),
                  ),
              ],
            ),
            ?footer,
          ],
        ),
      ),
    );
  }

  Widget _buildInvitationCard(AppAlert alert, bool stillPending) {
    final busy = _busyTokens.contains(alert.inviteToken);
    return _card(
      alert: alert,
      border: const Color(0xFFD9D4F7),
      iconBg: const Color(0xFFEDE9FE),
      iconFg: const Color(0xFF5B5BD6),
      icon: Icons.mail_outline,
      footer: !stillPending
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: busy ? null : () => _respond(alert, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF5B5BD6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: busy
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Text('Accept', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: busy ? null : () => _respond(alert, false),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                      child: const Text('Decline'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildBudgetCard(AppAlert alert) {
    final over = alert.type == 'budget_100';
    return _card(
      alert: alert,
      border: over ? const Color(0xFFF8C5C5) : const Color(0xFFFFE1A8),
      iconBg: over ? const Color(0xFFFDECEC) : const Color(0xFFFFF3D6),
      iconFg: over ? Colors.red : const Color(0xFFB8860B),
      icon: over ? Icons.error_outline : Icons.warning_amber_rounded,
    );
  }

  Widget _buildActivityCard(AppAlert alert) {
    return _card(
      alert: alert,
      border: const Color(0xFFE6F4EC),
      iconBg: const Color(0xFFE7F7EF),
      iconFg: const Color(0xFF22C58B),
      icon: Icons.receipt_long,
    );
  }

  Widget _buildReminderCard(Trip trip) {
    final start = DateTime.tryParse(trip.startDate ?? '');
    final now = DateTime.now();
    final daysUntil = start != null
        ? start.difference(DateTime(now.year, now.month, now.day)).inDays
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
            child: const Icon(Icons.event_available, color: Color(0xFF5B5BD6)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(trip.tripName, style: const TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12.5)),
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
          Text('No alerts right now', style: TextStyle(color: Colors.grey.shade500, fontSize: 15)),
        ],
      ),
    );
  }
}
