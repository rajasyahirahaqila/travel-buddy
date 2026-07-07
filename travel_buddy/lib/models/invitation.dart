class Invitation {
  final int id;
  final String inviteeEmail;
  final String status; // 'pending'

  Invitation({
    required this.id,
    required this.inviteeEmail,
    required this.status,
  });

  factory Invitation.fromJson(Map<String, dynamic> json) {
    return Invitation(
      id: json['id'],
      inviteeEmail: json['invitee_email'],
      status: json['status'],
    );
  }
}
