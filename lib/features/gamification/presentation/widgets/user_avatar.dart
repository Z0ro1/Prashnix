import 'package:flutter/material.dart';

/// Reusable avatar widget for leaderboard and user profile.
/// Resolves avatar filename to valid assets with fallback.
class UserAvatar extends StatelessWidget {
  final String? avatarId;
  final String username;
  final double size;
  final Color? borderColor;
  final double borderWidth;

  const UserAvatar({
    super.key,
    required this.avatarId,
    this.username = '',
    this.size = 46,
    this.borderColor,
    this.borderWidth = 2,
  });

  static const List<String> availableAvatars = [
    'Aishwarya.webp',
    'Ajit.webp',
    'Anvi.webp',
    'karan.webp',
    'Kavya.webp',
    'Nandini.webp',
    'Omkar.webp',
    'Shlok.webp',
  ];

  static const String defaultAvatar = 'Shlok.webp';

  static const Map<String, String> _numberedAvatarMap = {
    '1': 'Shlok.webp',
    '2': 'karan.webp',
    '3': 'Ajit.webp',
    '4': 'Aishwarya.webp',
    '5': 'Anvi.webp',
    '6': 'Kavya.webp',
    '7': 'Omkar.webp',
    '8': 'Nandini.webp',
  };

  /// Normalizes stored or legacy avatar identifiers to a valid filename in [availableAvatars].
  static String normalizeAvatarId(String? rawId) {
    if (rawId == null || rawId.trim().isEmpty) {
      return defaultAvatar;
    }

    var candidate = rawId.trim();
    if (candidate.startsWith('assets/avatars/')) {
      candidate = candidate.substring('assets/avatars/'.length);
    }

    final lower = candidate.toLowerCase();
    final stem = lower.replaceFirst(RegExp(r'\.(webp|png|jpg|jpeg)$'), '');

    for (final file in availableAvatars) {
      final fileLower = file.toLowerCase();
      final fileStem = fileLower.replaceFirst('.webp', '');
      if (fileLower == lower || fileStem == stem) {
        return file;
      }
    }

    final digitMatch = RegExp(r'(\d+)').firstMatch(stem);
    if (digitMatch != null) {
      final numberKey = int.tryParse(digitMatch.group(1) ?? '')?.toString();
      if (numberKey != null && _numberedAvatarMap.containsKey(numberKey)) {
        return _numberedAvatarMap[numberKey]!;
      }
    }

    // Legacy or unrecognized non-empty IDs map deterministically to one of the valid avatars.
    final bucket = lower.codeUnits.fold<int>(0, (sum, unit) => sum + unit) %
        availableAvatars.length;
    return availableAvatars[bucket];
  }

  static String resolveAvatarPath(String? rawId) {
    final trimmed = rawId?.trim() ?? '';
    if (trimmed.startsWith('assets/') && !trimmed.startsWith('assets/avatars/')) {
      return trimmed;
    }
    return 'assets/avatars/${normalizeAvatarId(rawId)}';
  }

  @override
  Widget build(BuildContext context) {
    final raw = avatarId?.trim();
    final isNetwork = raw != null && (raw.startsWith('http://') || raw.startsWith('https://'));
    final assetPath = resolveAvatarPath(avatarId);
    final initial = username.trim().isNotEmpty ? username.trim()[0].toUpperCase() : '?';

    Widget imageWidget;
    if (isNetwork) {
      imageWidget = Image.network(
        raw,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (context, error, stackTrace) => _buildFallback(initial),
      );
    } else {
      imageWidget = Image.asset(
        assetPath,
        fit: BoxFit.cover,
        width: size,
        height: size,
        errorBuilder: (context, error, stackTrace) => _buildFallback(initial),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: borderColor != null
            ? Border.all(color: borderColor!, width: borderWidth)
            : null,
        boxShadow: borderColor != null
            ? [
                BoxShadow(
                  color: borderColor!.withValues(alpha: 0.25),
                  blurRadius: 8,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: ClipOval(child: imageWidget),
    );
  }

  Widget _buildFallback(String initial) {
    return Container(
      color: const Color(0xFF283B46),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: size * 0.45,
        ),
      ),
    );
  }
}
