import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/app_alert.dart';
import '../services/alert_service.dart';
import '../services/notification_service.dart';

// Listens to users/{uid}/alerts while the user is logged in. For each new
// alert it shows an in-app banner and a local notification (spec 8.4).
// The first snapshot is skipped so old alerts do not pop up on app start.
// Disposed (and the listener cancelled) on logout.
class AlertsListener extends StatefulWidget {
  final Widget child;
  final VoidCallback? onOpenAlerts;

  const AlertsListener({super.key, required this.child, this.onOpenAlerts});

  @override
  State<AlertsListener> createState() => _AlertsListenerState();
}

class _AlertsListenerState extends State<AlertsListener> {
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  bool _first = true;
  Timer? _hideTimer;

  @override
  void initState() {
    super.initState();
    NotificationService.init();
    _sub = AlertService.query()?.snapshots().listen(
      _onSnapshot,
      // e.g. permission-denied for a moment while logging out.
      onError: (Object _) {},
    );
  }

  // Most important first, when one change creates several alerts at once
  // (e.g. "over budget" and "new expense").
  static const _priority = ['budget_100', 'budget_80', 'invitation', 'new_expense'];

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snap) {
    if (_first) {
      _first = false;
      return;
    }
    final fresh = <AppAlert>[];
    for (final change in snap.docChanges) {
      if (change.type != DocumentChangeType.added) continue;
      final alert = AppAlert.fromFirestore(change.doc);
      if (alert.isRead) continue;
      fresh.add(alert);
      NotificationService.show(alert.title, alert.body);
    }
    if (fresh.isEmpty) return;
    int rank(AppAlert a) {
      final i = _priority.indexOf(a.type);
      return i < 0 ? _priority.length : i;
    }
    fresh.sort((a, b) => rank(a).compareTo(rank(b)));
    _showBanner(fresh.first);
  }

  OverlayEntry? _banner;

  // One banner at the top of the screen, above whichever page is open.
  // (A MaterialBanner would appear once per nested Scaffold.)
  void _showBanner(AppAlert alert) {
    if (!mounted) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    final (icon, color, bg) = switch (alert.type) {
      'budget_100' => (Icons.error_outline, Colors.red, const Color(0xFFFDECEC)),
      'budget_80' => (Icons.warning_amber_rounded, const Color(0xFFB8860B), const Color(0xFFFFF3D6)),
      'invitation' => (Icons.mail_outline, const Color(0xFF5B5BD6), const Color(0xFFEDE9FE)),
      _ => (Icons.receipt_long, const Color(0xFF22C58B), const Color(0xFFE7F7EF)),
    };

    _hideBanner();
    _banner = OverlayEntry(
      builder: (context) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Material(
              key: const ValueKey('alert-banner'),
              color: bg,
              elevation: 6,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(icon, color: color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(alert.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 2),
                              Text(alert.body),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () {
                            _hideBanner();
                            widget.onOpenAlerts?.call();
                          },
                          child: const Text('View'),
                        ),
                        TextButton(onPressed: _hideBanner, child: const Text('Dismiss')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_banner!);
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 8), _hideBanner);
  }

  void _hideBanner() {
    _hideTimer?.cancel();
    _banner?.remove();
    _banner = null;
  }

  @override
  void dispose() {
    _hideBanner();
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
