import 'package:flutter/material.dart';
import 'home/home_page.dart';
import 'trip/trips_list_page.dart';
import 'expenses/expense_screen.dart';
import 'alerts/alerts_page.dart';
import 'profile/profile_page.dart';
import '../services/alert_service.dart';
import '../widgets/alerts_listener.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _currentIndex = 1;
  late final Stream<int> _unreadStream = AlertService.streamUnreadCount();

  void _goToTab(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(onNavigateToTab: _goToTab),
      const TripsListPage(),
      const ExpenseScreen(),
      const AlertsPage(),
      const ProfilePage(),
    ];

    // AlertsListener shows a banner and a local notification for each new
    // alert while the user is logged in.
    return AlertsListener(
      onOpenAlerts: () => _goToTab(3),
      child: Scaffold(
      body: pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _goToTab,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF5B5BD6),
        unselectedItemColor: Colors.grey,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            label: 'Home',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.luggage_outlined),
            label: 'Trips',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet_outlined),
            label: 'Wallet',
          ),
          BottomNavigationBarItem(
            // Unread count badge.
            icon: StreamBuilder<int>(
              stream: _unreadStream,
              builder: (context, snap) {
                final unread = snap.data ?? 0;
                return Badge(
                  isLabelVisible: unread > 0,
                  label: Text(unread > 99 ? '99+' : '$unread'),
                  child: const Icon(Icons.notifications_outlined),
                );
              },
            ),
            label: 'Alerts',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
        ],
      ),
    ),
    );
  }
}
