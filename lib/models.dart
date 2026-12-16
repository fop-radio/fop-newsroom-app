int? _int(dynamic v) => v is num ? v.toInt() : int.tryParse('${v ?? ''}');
String? _str(dynamic v) {
  if (v == null) return null;
  final s = v.toString();
  return s.isEmpty ? null : s;
}

DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
List<String> _strings(dynamic v) => v is List ? v.map((e) => e.toString()).toList() : const [];

class Staff {
  Staff({required this.id, required this.name, required this.staffNumber, required this.role, required this.categories});

  final int id;
  final String name;
  final String staffNumber;
  final String role; // reporter | editor | dj
  final List<String> categories;

  bool get isReporter => role == 'reporter';
  bool get isEditor => role == 'editor';
  bool get isDj => role == 'dj';
  bool get writesNews => isReporter || isEditor;

  String get roleLabel => switch (role) {
        'editor' => 'Editor',
        'dj' => 'DJ',
        _ => 'Reporter',
      };

  factory Staff.fromJson(Map<String, dynamic> j) => Staff(
        id: _int(j['id']) ?? 0,
        name: _str(j['name']) ?? '',
        staffNumber: _str(j['staff_number']) ?? '',
        role: _str(j['role']) ?? 'reporter',
        categories: _strings(j['categories']),
      );

  Map<String, dynamic> toJson() =>
      {'id': id, 'name': name, 'staff_number': staffNumber, 'role': role, 'categories': categories};
}

class Article {
  Article({
    required this.id,
    required this.status,
    required this.title,
    this.subtitle,
    this.deskCategory,
    this.authorName,
    this.featuredImage,
    this.bodyText = '',
    this.publishedAt,
    this.location,
    this.writingStyle,
    this.embargoUntil,
    this.reporterStaffId,
    this.editorStaffId,
    this.dateUpdated,
    this.sourcesInternal,
    this.canEdit = false,
    this.canPublish = false,
    this.canRequestChanges = false,
    this.canSubmit = false,
  });

  final int id;
  final String status;
  final String title;
  final String? subtitle;
  final String? deskCategory;
  final String? authorName;
  final String? featuredImage;
  final String bodyText;
  final DateTime? publishedAt;
  final String? location;
  final String? writingStyle;
  final DateTime? embargoUntil;
  final int? reporterStaffId;
  final int? editorStaffId;
  final DateTime? dateUpdated;
  final String? sourcesInternal;
  final bool canEdit;
  final bool canPublish;
  final bool canRequestChanges;
  final bool canSubmit;

  factory Article.fromJson(Map<String, dynamic> j) => Article(
        id: _int(j['id']) ?? 0,
        status: _str(j['status']) ?? 'draft',
        title: _str(j['title']) ?? '(no headline)',
        subtitle: _str(j['subtitle']),
        deskCategory: _str(j['desk_category']),
        authorName: _str(j['author_name']),
        featuredImage: j['featured_image'] is Map ? _str((j['featured_image'] as Map)['id']) : _str(j['featured_image']),
        bodyText: _str(j['body_text']) ?? '',
        publishedAt: _date(j['published_at']),
        location: _str(j['location']),
        writingStyle: _str(j['writing_style']),
        embargoUntil: _date(j['embargo_until']),
        reporterStaffId: _int(j['reporter_staff_id']),
        editorStaffId: _int(j['editor_staff_id']),
        dateUpdated: _date(j['date_updated']) ?? _date(j['date_created']),
        sourcesInternal: _str(j['sources_internal']),
        canEdit: j['can_edit'] == true,
        canPublish: j['can_publish'] == true,
        canRequestChanges: j['can_request_changes'] == true,
        canSubmit: j['can_submit'] == true,
      );
}

class Note {
  Note({required this.id, required this.authorName, required this.type, required this.message, this.createdAt});

  final int id;
  final String authorName;
  final String type; // comment | change_request | system
  final String message;
  final DateTime? createdAt;

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        id: _int(j['id']) ?? 0,
        authorName: _str(j['author_name']) ?? 'Newsroom',
        type: _str(j['note_type']) ?? 'comment',
        message: _str(j['message']) ?? '',
        createdAt: _date(j['created_at']),
      );
}

class SplashItem {
  SplashItem({
    required this.id,
    required this.isActive,
    required this.type,
    required this.title,
    this.message,
    this.bannerImage,
    this.ctaText,
    this.targetRoute,
    this.autoDismissSeconds = 6,
  });

  final int id;
  final bool isActive;
  final String type;
  final String title;
  final String? message;
  final String? bannerImage;
  final String? ctaText;
  final String? targetRoute;
  final int autoDismissSeconds;

  factory SplashItem.fromJson(Map<String, dynamic> j) => SplashItem(
        id: _int(j['id']) ?? 0,
        isActive: j['is_active'] == true,
        type: _str(j['notification_type']) ?? 'upcoming_show',
        title: _str(j['title']) ?? '',
        message: _str(j['message']),
        bannerImage: j['banner_image'] is Map ? _str((j['banner_image'] as Map)['id']) : _str(j['banner_image']),
        ctaText: _str(j['cta_button_text']),
        targetRoute: _str(j['target_route']),
        autoDismissSeconds: _int(j['auto_dismiss_seconds']) ?? 6,
      );
}

class TickerItem {
  TickerItem({required this.id, required this.text, required this.isActive, this.sortOrder});

  final int id;
  final String text;
  final bool isActive;
  final int? sortOrder;

  factory TickerItem.fromJson(Map<String, dynamic> j) => TickerItem(
        id: _int(j['id']) ?? 0,
        text: _str(j['headline_text']) ?? '',
        isActive: j['is_active'] == true,
        sortOrder: _int(j['sort_order']),
      );
}

class StyleOption {
  const StyleOption(this.value, this.label);
  final String value;
  final String label;
}

class NewsroomConfig {
  const NewsroomConfig({required this.desks, required this.styles});
  final List<String> desks;
  final List<StyleOption> styles;

  static const fallback = NewsroomConfig(
    desks: ['Local', 'National', 'Music', 'Sport', 'Entertainment', 'Breaking'],
    styles: [
      StyleOption('hard_news', 'Hard news (inverted pyramid)'),
      StyleOption('breaking', 'Breaking news flash'),
      StyleOption('feature', 'Feature story'),
      StyleOption('interview', 'Interview / Q&A'),
      StyleOption('sports', 'Sports report'),
      StyleOption('review', 'Music & entertainment review'),
      StyleOption('community', 'Community notice / announcement'),
      StyleOption('radio_script', 'On-air radio script'),
    ],
  );

  factory NewsroomConfig.fromJson(Map<String, dynamic> j) {
    final desks = _strings(j['desks']);
    final styles = (j['styles'] is List ? j['styles'] as List : const [])
        .whereType<Map>()
        .map((m) => StyleOption(m['value'].toString(), (m['label'] ?? m['value']).toString()))
        .toList();
    return NewsroomConfig(
      desks: desks.isEmpty ? fallback.desks : desks,
      styles: styles.isEmpty ? fallback.styles : styles,
    );
  }

  String styleLabel(String? v) => styles.firstWhere((s) => s.value == v, orElse: () => StyleOption(v ?? '', v ?? '')).label;
}

class Summary {
  const Summary({this.mineOpen = 0, this.changesRequested = 0, this.reviewQueue = 0});
  final int mineOpen;
  final int changesRequested;
  final int reviewQueue;

  factory Summary.fromJson(Map<String, dynamic> j) => Summary(
        mineOpen: _int(j['mine_open']) ?? 0,
        changesRequested: _int(j['changes_requested']) ?? 0,
        reviewQueue: _int(j['review_queue']) ?? 0,
      );
}

/// Draft returned by automatic story writing.
class AiDraft {
  AiDraft({required this.title, required this.subtitle, required this.bodyText, required this.provider, required this.model});
  final String title;
  final String subtitle;
  final String bodyText;
  final String provider;
  final String model;

  factory AiDraft.fromJson(Map<String, dynamic> j) => AiDraft(
        title: _str(j['title']) ?? '',
        subtitle: _str(j['subtitle']) ?? '',
        bodyText: _str(j['body_text']) ?? '',
        provider: _str(j['provider']) ?? '',
        model: _str(j['model']) ?? '',
      );
}
