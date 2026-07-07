class Member {
  final int id;
  final int userId;
  final String name;
  final String email;
  final String role;

  Member({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
  });

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'] ?? 0,

      // Trip API returns the actual user's id as "id".
      // Other member APIs may return "user_id".
      userId: json['user_id'] ?? json['id'] ?? 0,

      name: json['name'] ?? '',

      email: json['email'] ?? '',

      // Keep compatibility with the existing Members page.
      role: json['role'] ?? 'Joined',
    );
  }
}
