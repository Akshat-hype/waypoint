enum MemberRole { owner, editor, viewer }

enum MemberStatus { pending, accepted, declined }

class TripMember {
  final String tripId;
  final String userId;
  final MemberRole role;
  final MemberStatus status;
  final String? invitedBy;
  final DateTime invitedAt;

  const TripMember({
    required this.tripId,
    required this.userId,
    this.role = MemberRole.editor,
    this.status = MemberStatus.pending,
    this.invitedBy,
    required this.invitedAt,
  });

  TripMember copyWith({MemberRole? role, MemberStatus? status}) => TripMember(
        tripId: tripId,
        userId: userId,
        role: role ?? this.role,
        status: status ?? this.status,
        invitedBy: invitedBy,
        invitedAt: invitedAt,
      );

  factory TripMember.fromJson(Map<String, dynamic> j) => TripMember(
        tripId: j['trip_id'] as String,
        userId: j['user_id'] as String,
        role: MemberRole.values.byName(j['role'] as String),
        status: MemberStatus.values.byName(j['status'] as String),
        invitedBy: j['invited_by'] as String?,
        invitedAt: DateTime.parse(j['invited_at'] as String),
      );

  Map<String, dynamic> toJson() => {
        'trip_id': tripId,
        'user_id': userId,
        'role': role.name,
        'status': status.name,
        'invited_by': invitedBy,
        'invited_at': invitedAt.toIso8601String(),
      };
}
