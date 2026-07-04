class Member {
  final int id;
  final int userId;
  final String name;
  final String email;
  final String role; // 'Owner' or 'Joined'

  Member({
    required this.id,
    required this.userId,
    required this.name,
    required this.email,
    required this.role,
  });

  factory Member.fromJson(Map<String, dynamic> json) {
    return Member(
      id: json['id'],
      userId: json['user_id'],
      name: json['name'],
      email: json['email'],
      role: json['role'],
    );
  }
}