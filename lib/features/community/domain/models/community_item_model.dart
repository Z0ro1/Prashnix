enum CommunityItemType {
  image,
  notice,
  announcement,
  studyTip;

  static CommunityItemType fromString(String value) {
    switch (value.toLowerCase()) {
      case 'image':
        return CommunityItemType.image;
      case 'notice':
        return CommunityItemType.notice;
      case 'announcement':
        return CommunityItemType.announcement;
      case 'study_tip':
      case 'studytip':
      case 'tip':
        return CommunityItemType.studyTip;
      default:
        return CommunityItemType.notice;
    }
  }

  String toDbString() {
    switch (this) {
      case CommunityItemType.image:
        return 'image';
      case CommunityItemType.notice:
        return 'notice';
      case CommunityItemType.announcement:
        return 'announcement';
      case CommunityItemType.studyTip:
        return 'study_tip';
    }
  }

  String localizedLabel(bool isMarathi) {
    switch (this) {
      case CommunityItemType.image:
        return isMarathi ? 'कम्युनिटी फीड' : 'Community Feed';
      case CommunityItemType.notice:
        return isMarathi ? 'सूचना' : 'Notice';
      case CommunityItemType.announcement:
        return isMarathi ? 'घोषणा' : 'Announcement';
      case CommunityItemType.studyTip:
        return isMarathi ? 'चालू घडामोडी' : 'Current Affairs';
    }
  }

  String get marathiLabel => localizedLabel(true);
}

class CommunityItemModel {
  final String id;
  final CommunityItemType type;
  final String title;
  final String content;
  final String? imageUrl;
  final String badgeTag;
  final String? actionUrl;
  final String fitMode; // 'cover' or 'contain'
  final bool isPinned;
  final bool isActive;
  final DateTime createdAt;

  const CommunityItemModel({
    required this.id,
    required this.type,
    required this.title,
    this.content = '',
    this.imageUrl,
    this.badgeTag = 'नवीन',
    this.actionUrl,
    this.fitMode = 'cover',
    this.isPinned = false,
    this.isActive = true,
    required this.createdAt,
  });

  factory CommunityItemModel.fromJson(Map<String, dynamic> json) {
    return CommunityItemModel(
      id: json['id']?.toString() ?? '',
      type: CommunityItemType.fromString(json['type']?.toString() ?? 'notice'),
      title: json['title']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      badgeTag: json['badge_tag']?.toString() ?? 'नवीन',
      actionUrl: json['action_url']?.toString(),
      fitMode: json['fit_mode']?.toString() ?? 'cover',
      isPinned: json['is_pinned'] == true || json['is_pinned'] == 1,
      isActive: json['is_active'] != false && json['is_active'] != 0,
      createdAt: json['created_at'] != null
          ? (DateTime.tryParse(json['created_at'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'type': type.toDbString(),
      'title': title,
      'content': content,
      if (imageUrl != null) 'image_url': imageUrl,
      'badge_tag': badgeTag,
      if (actionUrl != null) 'action_url': actionUrl,
      'fit_mode': fitMode,
      'is_pinned': isPinned,
      'is_active': isActive,
      'created_at': createdAt.toIso8601String(),
    };
  }

  CommunityItemModel copyWith({
    String? id,
    CommunityItemType? type,
    String? title,
    String? content,
    String? imageUrl,
    String? badgeTag,
    String? actionUrl,
    String? fitMode,
    bool? isPinned,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return CommunityItemModel(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      content: content ?? this.content,
      imageUrl: imageUrl ?? this.imageUrl,
      badgeTag: badgeTag ?? this.badgeTag,
      actionUrl: actionUrl ?? this.actionUrl,
      fitMode: fitMode ?? this.fitMode,
      isPinned: isPinned ?? this.isPinned,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
