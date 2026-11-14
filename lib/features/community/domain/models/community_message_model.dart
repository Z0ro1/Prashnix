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

  /// Human-friendly Marathi countdown string.
  String get remainingFormatted {
    final left = remainingMinutes;
    if (left <= 0) return 'कालबाह्य';
    if (left == 1) return '१ मिनिट शिल्लक';
    final marathiDigits = ['०', '१', '२', '३', '४', '५', '६', '७', '८', '९'];
    final leftStr = left.toString().split('').map((char) {
      final d = int.tryParse(char);
      return d != null ? marathiDigits[d] : char;
    }).join('');
    return '$leftStr मि शिल्लक';
  }

  factory CommunityMessageModel.fromJson(Map<String, dynamic> json) {
    return CommunityMessageModel(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      username: json['username']?.toString().trim().isNotEmpty == true
          ? json['username'].toString().trim()
          : 'स्पर्धक',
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

  /// Strict validator for Community Chat:
  /// ONLY text (Devanagari, Latin, Numbers, Standard Punctuation) and Emojis are allowed.
  /// Disallows links, raw URLs, and HTML/script code.
  static String? validateTextAndEmoji(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      return 'कृपया संदेश प्रविष्ट करा.';
    }
    if (trimmed.length > 280) {
      return 'संदेश २८० अक्षरांपेक्षा मोठा असू शकत नाही.';
    }

    // Check for links, urls, protocols
    final urlRegex = RegExp(r'(https?:\/\/|www\.|\.com|\.in|\.org|\.net|\.edu|\.gov|bit\.ly|t\.me)', caseSensitive: false);
    if (urlRegex.hasMatch(trimmed)) {
      return 'सुरक्षेच्या कारणास्तव चॅटमध्ये कोणतीही लिंक अनुमत नाही.';
    }

    // Check for HTML/Script tags
    if (trimmed.contains('<') || trimmed.contains('>')) {
      return 'विशेष टॅग किंवा कोड अनुमत नाही.';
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
