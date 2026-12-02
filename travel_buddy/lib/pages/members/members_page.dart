import 'package:flutter/material.dart';
import '../../models/member.dart';
import '../../models/invitation.dart';
import '../../services/auth_service.dart';
import '../../services/member_service.dart';

class MembersPage extends StatefulWidget {
  final String tripId;
  final String ownerId;
  const MembersPage({super.key, required this.tripId, required this.ownerId});

  @override
  State<MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<MembersPage> {
  // Live members, and the invitations I sent that are still pending.
  late final Stream<List<Member>> _membersStream =
      MemberService.streamMembers(widget.tripId);
  late final Stream<List<Invitation>> _invitesStream =
      MemberService.streamMyPendingInvitations(widget.tripId);
  List<Member> members = [];
  List<Invitation> invitations = [];

  final _inviteController = TextEditingController();
  bool _isSending = false;

  bool get _iAmOwner => AuthService.currentUid == widget.ownerId;

  @override
  void dispose() {
    _inviteController.dispose();
    super.dispose();
  }

  Future<void> _sendInvite() async {
    final email = _inviteController.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email.')),
      );
      return;
    }

    setState(() => _isSending = true);
    try {
      await MemberService.sendInvitation(tripId: widget.tripId, email: email);
      _inviteController.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Invitation sent to $email.')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to invite: $e')));
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _removeMember(Member member) async {
    // Confirm before removing.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove member?'),
        content: Text('Remove ${member.name} from this trip?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await MemberService.removeMember(widget.tripId, member.id);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        // Strips the "Exception: " prefix for a cleaner message.
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  // Derives a display name from an email, e.g. 'ava.patel@x.com' -> 'Ava Patel'.
  String _nameFromEmail(String email) {
    final local = email.split('@').first;
    return local
        .split(RegExp(r'[._]'))
        .map((p) => p.isEmpty ? p : '${p[0].toUpperCase()}${p.substring(1)}')
        .join(' ');
  }

  // A consistent colour per person, based on their initials.
  Color _avatarColor(String seed) {
    final colors = [
      const Color(0xFF3B82F6),
      const Color(0xFF22C58B),
      const Color(0xFFF5A623),
      const Color(0xFF8B7CF6),
      const Color(0xFFE85C9A),
    ];
    return colors[seed.hashCode.abs() % colors.length];
  }

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts[0][0]}${parts.last[0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Members'),
        backgroundColor: const Color(0xFFF7F9FC),
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: StreamBuilder<List<Member>>(
        stream: _membersStream,
        builder: (context, memberSnap) {
          return StreamBuilder<List<Invitation>>(
            stream: _invitesStream,
            builder: (context, inviteSnap) {
              final error = memberSnap.error ?? inviteSnap.error;
              if (error != null) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Error: $error'),
                  ),
                );
              }
              if (!memberSnap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              members = memberSnap.data!;
              invitations = inviteSnap.data ?? const [];
              return buildBody();
            },
          );
        },
      ),
    );
  }

  Widget buildBody() {

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        _buildInviteBox(),
        const SizedBox(height: 24),
        if (members.isNotEmpty) ...[
          Text(
            'ACCEPTED · ${members.length}',
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ...members.map(_buildMemberTile),
        ],
        if (invitations.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            'PENDING · ${invitations.length}',
            style: const TextStyle(
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ...invitations.map(_buildInvitationTile),
        ],
      ],
    );
  }

  Widget _buildInviteBox() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Invite a traveler',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          const Text(
            'They’ll get an invitation in their Alerts.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _inviteController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    hintText: 'friend@email.com',
                    prefixIcon: const Icon(Icons.mail_outline),
                    filled: true,
                    fillColor: const Color(0xFFF7F9FC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: _isSending ? null : _sendInvite,
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: const Color(0xFF5B5BD6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: _isSending
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send, color: Colors.white),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMemberTile(Member m) {
    final isOwner = m.isOwner;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _avatar(m.name),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  m.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  m.email,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          _badge(
            isOwner ? 'Owner' : 'Joined',
            const Color(0xFF22C58B),
            const Color(0xFFE7F7EF),
          ),
          if (!isOwner && _iAmOwner)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.grey),
              onPressed: () => _removeMember(m),
            ),
        ],
      ),
    );
  }

  Widget _buildInvitationTile(Invitation inv) {
    final name = _nameFromEmail(inv.inviteeEmail);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _avatar(name),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(
                  inv.inviteeEmail,
                  style: const TextStyle(color: Colors.grey, fontSize: 13),
                ),
              ],
            ),
          ),
          _badge('Pending', const Color(0xFFF5A623), const Color(0xFFFDF3E0)),
        ],
      ),
    );
  }

  Widget _avatar(String name) {
    return CircleAvatar(
      radius: 24,
      backgroundColor: _avatarColor(name),
      child: Text(
        _initials(name),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _badge(String text, Color fg, Color bg) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(color: fg, fontWeight: FontWeight.w600, fontSize: 13),
      ),
    );
  }
}
