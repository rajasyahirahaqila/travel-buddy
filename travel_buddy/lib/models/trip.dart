import 'package:cloud_firestore/cloud_firestore.dart';

// trips/{tripId} in Cloud Firestore. Money is in integer cents of
// [baseCurrency]. totalSpentCents and percentUsed are written only by the
// Travel Buddy API.
class Trip {
  final String id;
  final String name;
  final String destination;
  final String? startDate; // 'YYYY-MM-DD'
  final String? endDate;
  final int budgetCents;
  final String baseCurrency;
  final String? description;
  final String cover; // bundled preset: sunset, city, beach, mountain
  final String? coverImageUrl; // uploaded photo (Cloudinary), optional
  final String createdBy;
  final List<String> memberIds;
  final int totalSpentCents;

  Trip({
    required this.id,
    required this.name,
    required this.destination,
    this.startDate,
    this.endDate,
    required this.budgetCents,
    this.baseCurrency = 'MYR',
    this.description,
    this.cover = 'sunset',
    this.coverImageUrl,
    required this.createdBy,
    this.memberIds = const [],
    this.totalSpentCents = 0,
  });

  factory Trip.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final url = d['coverImageUrl'] as String?;
    return Trip(
      id: doc.id,
      name: d['name'] ?? '',
      destination: d['destination'] ?? '',
      startDate: d['startDate'],
      endDate: d['endDate'],
      budgetCents: (d['budgetCents'] as num?)?.toInt() ?? 0,
      baseCurrency: d['baseCurrency'] ?? 'MYR',
      description: (d['description'] as String?)?.isNotEmpty == true ? d['description'] : null,
      cover: d['cover'] ?? 'sunset',
      coverImageUrl: url != null && url.isNotEmpty ? url : null,
      createdBy: d['createdBy'] ?? '',
      memberIds: List<String>.from(d['memberIds'] ?? const []),
      totalSpentCents: (d['totalSpentCents'] as num?)?.toInt() ?? 0,
    );
  }

  // Names kept from the Laravel version so the screens change less.
  String get tripName => name;
  int get memberCount => memberIds.length;
  int get remainingCents => budgetCents - totalSpentCents;

  // Calculated on the device so an edited budget shows correctly at once
  // (spec 7.4 note).
  double get usedFraction => budgetCents > 0 ? totalSpentCents / budgetCents : 0;
  int get usedPercent => (usedFraction * 100).round();

  bool isOwner(String? uid) => uid != null && uid == createdBy;
}
