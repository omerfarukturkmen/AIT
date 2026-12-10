/// Free plan: how many videos may still be uploaded today (backend
/// quota.py). Premium members have no daily limit.
class VideoQuota {
  final bool premium;
  final int dailyLimit;
  final int remaining;

  const VideoQuota({
    required this.premium,
    required this.dailyLimit,
    required this.remaining,
  });

  /// Whether [count] more videos may be uploaded today.
  bool allows(int count) => premium || count <= remaining;

  factory VideoQuota.fromJson(Map<String, dynamic> json) => VideoQuota(
    premium: json['premium'] as bool? ?? false,
    dailyLimit: (json['daily_limit'] as num?)?.toInt() ?? 0,
    remaining: (json['remaining'] as num?)?.toInt() ?? 0,
  );
}
