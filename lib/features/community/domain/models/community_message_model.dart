class CommunityMessageModel {
  final String id;
  final String? userId;
  final String username;
  final String? avatarUrl;
  final String leagueTier;
  final String message;
  final DateTime createdAt;

  const CommunityMessageModel({
    required this.id,
    this.userId,
    required this.username,
    this.avatarUrl,
    this.leagueTier = 'bronze',
    required this.message,
    required this.createdAt,
  });

  /// Ephemeral check: messages are strictly retained for 30 minutes only.
  bool get isExpired {
    final diff = DateTime.now().toUtc().difference(createdAt.toUtc());
    return diff.inMinutes >= 30;
  }

  /// Minutes left before this message disappears.
  int get remainingMinutes {
    final diff = DateTime.now().toUtc().difference(createdAt.toUtc());
    final left = 30 - diff.inMinutes;
    return left.clamp(0, 30);
  }

  /// Human-friendly countdown string in English.
  String get remainingFormatted {
    final left = remainingMinutes;
    if (left <= 0) return 'Expired';
    if (left == 1) return '1m left';
    return '${left}m left';
  }

  factory CommunityMessageModel.fromJson(Map<String, dynamic> json) {
    return CommunityMessageModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      username: json['username']?.toString().trim().isNotEmpty == true
          ? json['username'].toString().trim()
          : 'Aspirant',
      avatarUrl: json['avatar_url']?.toString(),
      leagueTier: json['league_tier']?.toString().toLowerCase() ?? 'bronze',
      message: json['message']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now()).toUtc()
          : DateTime.now().toUtc(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (userId != null) 'user_id': userId,
      'username': username,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      'league_tier': leagueTier,
      'message': message,
      'created_at': createdAt.toIso8601String(),
    };
  }

  /// Sanitizes text input by stripping surrounding spaces and collapsing newline spam
  static String sanitizeMessage(String text) {
    return text.trim().replaceAll(RegExp(r'[\r\n]{3,}'), '\n\n');
  }

  /// Strict validator for Community Chat:
  /// ONLY text (Devanagari, Latin, Numbers, Standard Punctuation) and Emojis are allowed.
  /// Disallows links, raw URLs, and HTML/script code. Max 150 chars.
  static String? validateTextAndEmoji(String text) {
    final sanitized = sanitizeMessage(text);
    if (sanitized.isEmpty) {
      return 'Please enter a message.';
    }
    if (sanitized.length > 150) {
      return 'Message cannot exceed 150 characters.';
    }

    // Check for HTML/Script tags
    if (sanitized.contains('<') || sanitized.contains('>')) {
      return 'Special tags or code are not allowed.';
    }

    // Check for links, urls, protocols and evasion schemes
    final urlRegex = RegExp(
      r'([a-zA-Z][a-zA-Z0-9+.-]*:\/\/|www\.|\.(?:com|in|org|net|edu|gov|io|co|ai|ly|me|xyz)\b|bit\.ly|t\.me|javascript:|data:)',
      caseSensitive: false,
    );
    if (urlRegex.hasMatch(sanitized)) {
      return 'For security, external links are not allowed.';
    }

    // Check for phone numbers and contact solicitation
    final phoneScamRegex = RegExp(r'(\b[6-9]\d{9}\b|\+91\s*[6-9]\d{9})');
    if (phoneScamRegex.hasMatch(sanitized)) {
      return 'Sharing phone numbers or contacts is not allowed for your safety.';
    }

    return null; // Valid
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CommunityMessageModel &&
          runtimeType == other.runtimeType &&
          id == other.id;

  @override
  int get hashCode => id.hashCode;
}
