import 'package:flutter/material.dart';
import '../../models/trip.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/trip_service.dart';
import '../../utils/avatars.dart';
import '../../utils/money.dart';
import '../../utils/trip_covers.dart';
import '../../widgets/trip_cover_image.dart';
import '../trip/trip_page.dart';
import '../trip/create_trip_page.dart';

enum _TripStatus { active, upcoming, past }

class HomePage extends StatefulWidget {
  final void Function(int tabIndex)? onNavigateToTab;

  const HomePage({super.key, this.onNavigateToTab});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  // Live profile and trips from Firestore.
  late final Stream<AppUser?> _userStream = AuthService.currentUserStream();
  late final Stream<List<Trip>> _tripsStream = TripService.streamMyTrips();
  AppUser? _user;
  List<Trip> _trips = [];
  String? _errorMessage;

  // Spending across trips budgeted in ringgit (trips in other base
  // currencies cannot be added together without converting).
  int get _totalSpentAllTripsCents => _trips
      .where((t) => t.baseCurrency == 'MYR')
      .fold(0, (sum, trip) => sum + trip.totalSpentCents);

  _TripStatus _statusOf(Trip trip) {
    if (trip.startDate == null || trip.endDate == null) return _TripStatus.upcoming;
    final start = DateTime.tryParse(trip.startDate!);
    final end = DateTime.tryParse(trip.endDate!);
    if (start == null || end == null) return _TripStatus.upcoming;
    final now = DateTime.now();
    if (now.isBefore(start)) return _TripStatus.upcoming;
    if (now.isAfter(end)) return _TripStatus.past;
    return _TripStatus.active;
  }

  String _emojiFor(String cover) {
    switch (cover) {
      case 'beach':
        return '🌴';
      case 'mountain':
        return '⛰️';
      case 'city':
        return '🏙️';
      case 'sunset':
      default:
        return '🌅';
    }
  }

  String _formatDateRange(String? start, String? end) {
    if (start == null || end == null) return '';
    final s = DateTime.tryParse(start);
    final e = DateTime.tryParse(end);
    if (s == null || e == null) return '';
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${s.day} – ${e.day} ${months[e.month - 1]} ${e.year}';
  }

  Future<void> _goToCreateTrip() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const CreateTripPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F1FB),
      body: SafeArea(
        child: StreamBuilder<AppUser?>(
          stream: _userStream,
          builder: (context, userSnap) => StreamBuilder<List<Trip>>(
            stream: _tripsStream,
            builder: (context, tripSnap) {
              if (!tripSnap.hasData && !tripSnap.hasError) {
                return const Center(child: CircularProgressIndicator());
              }
              _user = userSnap.data;
              _trips = tripSnap.data ?? const [];
              _errorMessage = tripSnap.hasError
                  ? 'Could not load your trips. Please check your connection.'
                  : null;
              return _buildBody();
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _buildGreeting(),
              const SizedBox(height: 20),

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

              _buildHeroBanner(),
              const SizedBox(height: 20),
              _buildStatsRow(),
              const SizedBox(height: 24),
              _buildTripsHeader(),
              const SizedBox(height: 12),
              _buildTripsList(),
            ],
          );
  }

  Widget _buildGreeting() {
    final avatarPath = Avatars.pathFor(_user?.avatarId ?? 0);
    final avatarUrl = _user?.avatarUrl;
    final ImageProvider? avatarImage = avatarUrl != null
        ? NetworkImage(avatarUrl)
        : (avatarPath != null ? AssetImage(avatarPath) : null);
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: const Color(0xFF5B5BD6),
          backgroundImage: avatarImage,
          child: avatarImage == null
              ? Text(
            (_user?.name.isNotEmpty ?? false)
                ? _user!.name[0].toUpperCase()
                : '?',
            style: const TextStyle(color: Colors.white, fontSize: 18),
          )
              : null,
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome back,',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            Row(
              children: [
                Text(
                  _user?.name ?? '',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 6),
                const Text('👋', style: TextStyle(fontSize: 18)),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildHeroBanner() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Stack(
        children: [
          Container(
            height: 170,
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFB9A8F5), Color(0xFFD7C9F7)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
          ),
          Positioned(
            right: -10,
            top: 0,
            bottom: 0,
            child: Opacity(
              opacity: 0.9,
              child: Image.asset(
                TripCovers.imageFor('mountain'),
                width: 220,
                fit: BoxFit.cover,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text(
                  'Where to next?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF2D2A4A),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Every trip is a new story.\nLet\'s plan your next adventure!',
                  style: TextStyle(color: Color(0xFF4A4766), fontSize: 13),
                ),
                const SizedBox(height: 14),
                _Hoverable(
                  child: ElevatedButton.icon(
                    onPressed: _goToCreateTrip,
                    icon: const Icon(Icons.add, size: 18, color: Colors.white),
                    label: const Text(
                      'Plan New Trip',
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5B5BD6),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return Row(
      children: [
        Expanded(
          child: _Hoverable(
            child: _statCard(
              icon: Icons.card_travel,
              iconBg: const Color(0xFFEDE9FE),
              iconColor: const Color(0xFF5B5BD6),
              value: '${_trips.length}',
              label: 'Total Trips',
              onTap: () => widget.onNavigateToTab?.call(1),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _Hoverable(
            child: _statCard(
              icon: Icons.account_balance_wallet_outlined,
              iconBg: const Color(0xFFDDF7EA),
              iconColor: const Color(0xFF22C58B),
              value: formatMoney(_totalSpentAllTripsCents, 'MYR', decimals: false),
              label: 'Total Spent',
              onTap: () => widget.onNavigateToTab?.call(2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _statCard({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
              child: Icon(Icons.chevron_right, size: 16, color: iconColor),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTripsHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: const [
            Icon(Icons.card_travel, size: 18, color: Color(0xFF5B5BD6)),
            SizedBox(width: 6),
            Text(
              'My Trips',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => widget.onNavigateToTab?.call(1),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            child: Row(
              children: [
                Text(
                  'View All',
                  style: TextStyle(
                    color: Color(0xFF5B5BD6),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(Icons.chevron_right, size: 18, color: Color(0xFF5B5BD6)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTripsList() {
    return SizedBox(
      height: 220,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          ..._trips.map(
                (trip) => Padding(
              padding: const EdgeInsets.only(right: 14),
              child: _Hoverable(child: _buildTripCard(trip)),
            ),
          ),
          _Hoverable(child: _buildCreateTripCard()),
        ],
      ),
    );
  }

  Widget _buildTripCard(Trip trip) {
    final status = _statusOf(trip);
    final progress = trip.usedFraction.clamp(0.0, 1.0);

    String badgeText;
    Color badgeBg;
    Color badgeFg;
    switch (status) {
      case _TripStatus.active:
        badgeText = 'Active';
        badgeBg = const Color(0xFFDDF7EA);
        badgeFg = const Color(0xFF1E9E63);
        break;
      case _TripStatus.upcoming:
        badgeText = 'Upcoming';
        badgeBg = const Color(0xFFFFF3D6);
        badgeFg = const Color(0xFFB8860B);
        break;
      case _TripStatus.past:
        badgeText = 'Past';
        badgeBg = Colors.black.withValues(alpha: 0.55);
        badgeFg = Colors.white;
        break;
    }

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => TripPage(tripId: trip.id)),
        );
      },
      child: Container(
        width: 260,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                TripCoverImage(trip: trip, height: 100, width: double.infinity),
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: badgeBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: badgeFg,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${trip.tripName} ${_emojiFor(trip.cover)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today,
                        size: 12,
                        color: Colors.grey,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        _formatDateRange(trip.startDate, trip.endDate),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: const Color(0xFFEFF1F5),
                      color: const Color(0xFF5B5BD6),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${formatMoney(trip.totalSpentCents, trip.baseCurrency, decimals: false)} / ${formatMoney(trip.budgetCents, trip.baseCurrency, decimals: false)}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF5B5BD6),
                        ),
                      ),
                      Row(
                        children: [
                          const Icon(
                            Icons.people_outline,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${trip.memberCount} Members',
                            style: const TextStyle(
                              fontSize: 11,
                              color: Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreateTripCard() {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: _goToCreateTrip,
      child: Container(
        width: 200,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFF5B5BD6), width: 1.4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: const BoxDecoration(
                    color: Color(0xFF5B5BD6),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Create New Trip',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Start planning your next adventure with your buddies!',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Wraps any widget with a subtle "lift" animation on mouse hover —
// gives clickable things a floating feel on desktop.
class _Hoverable extends StatefulWidget {
  final Widget child;
  const _Hoverable({required this.child});

  @override
  State<_Hoverable> createState() => _HoverableState();
}

class _HoverableState extends State<_Hoverable> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        transform: Matrix4.translationValues(0, _hovering ? -4 : 0, 0),
        child: widget.child,
      ),
    );
  }
}