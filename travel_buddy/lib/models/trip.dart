import 'member.dart';

class Trip {
  final int id;
  final String tripName;
  final String destination;
  final String? startDate;
  final String? endDate;
  final double budget;
  final double totalSpent;
  final double remaining;
  final int expenseCount;
  final int memberCount;
  final String? description;
  final String cover;
  final List<Member> members;

  Trip({
    required this.id,
    required this.tripName,
    required this.destination,
    this.startDate,
    this.endDate,
    required this.budget,
    required this.totalSpent,
    required this.remaining,
    required this.expenseCount,
    required this.memberCount,
    this.description,
    required this.cover,
    this.members = const [],
  });

  factory Trip.fromJson(Map<String, dynamic> json) {
    return Trip(
      id: json['id'],
      tripName: json['trip_name'] ?? '',
      destination: json['destination'] ?? '',
      startDate: json['start_date'],
      endDate: json['end_date'],
      budget: double.parse((json['budget'] ?? 0).toString()),
      totalSpent: double.parse((json['total_spent'] ?? 0).toString()),
      remaining: double.parse((json['remaining'] ?? 0).toString()),
      expenseCount: json['expense_count'] ?? 0,
      memberCount: json['member_count'] ?? 0,
      description: json['description'],
      cover: json['cover'] ?? 'sunset',

      members: (json['members'] as List<dynamic>? ?? [])
          .map((member) => Member.fromJson(member as Map<String, dynamic>))
          .toList(),
    );
  }
}
