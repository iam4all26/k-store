String _s(dynamic v) => v is String ? v : (v == null ? '' : '$v');
int _i(dynamic v) => v is num ? v.toInt() : int.tryParse('$v') ?? 0;
double _d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
bool _b(dynamic v) => v == true || v == 1 || v == '1';
List<String> _sl(dynamic v) => v is List ? v.map((e) => _s(e)).toList() : <String>[];
List<Map<String, dynamic>> _ml(dynamic v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];

class UserInfo {
  UserInfo({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.email,
  });

  final int id;
  final String username;
  final String displayName;
  final String role;
  final String email;

  bool get isAdmin => role == 'admin';
  bool get isStaff => role == 'admin' || role == 'moderator';

  factory UserInfo.fromJson(Map<String, dynamic> j) => UserInfo(
        id: _i(j['id']),
        username: _s(j['username']),
        displayName: _s(j['display_name']),
        role: _s(j['role']),
        email: _s(j['email']),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'display_name': displayName,
        'role': role,
        'email': email,
      };
}

class AppSummary {
  AppSummary({
    required this.id,
    required this.slug,
    required this.name,
    required this.tagline,
    required this.category,
    required this.platforms,
    required this.status,
    required this.featured,
    required this.published,
    required this.icon,
    required this.version,
    required this.rating,
    required this.ratingCount,
    required this.downloads,
    required this.play,
    this.package = '',
    this.versionCode = 0,
    this.premium = false,
  });

  final bool premium;

  final String package;
  final int versionCode;
  final int id;
  final String slug;
  final String name;
  final String tagline;
  final String category;
  final List<String> platforms;
  final String status;
  final bool featured;
  final bool published;
  final String icon;
  final String version;
  final double rating;
  final int ratingCount;
  final int downloads;
  final bool play;

  factory AppSummary.fromJson(Map<String, dynamic> j) => AppSummary(
        id: _i(j['id']),
        slug: _s(j['slug']),
        name: _s(j['name']),
        tagline: _s(j['tagline']),
        category: _s(j['category']),
        platforms: _sl(j['platforms']),
        status: _s(j['status']),
        featured: _b(j['featured']),
        published: _b(j['published']),
        icon: _s(j['icon']),
        version: _s(j['version']),
        rating: _d(j['rating']),
        ratingCount: _i(j['rating_count']),
        downloads: _i(j['downloads']),
        play: _b(j['play']),
        package: _s(j['package']),
        versionCode: _i(j['version_code']),
        premium: _b(j['premium']),
      );
}

class AppLink {
  AppLink({required this.kind, required this.label, required this.url});
  final String kind;
  final String label;
  final String url;
}

class ChangeItem {
  ChangeItem(this.version, this.notes);
  final String version;
  final String notes;
}

class AppDetail {
  AppDetail({
    required this.summary,
    required this.description,
    required this.updatedOn,
    required this.size,
    required this.highlights,
    required this.links,
    required this.screenshots,
    required this.changelog,
    required this.favorite,
  });

  final AppSummary summary;
  final String description;
  final String updatedOn;
  final String size;
  final List<String> highlights;
  final List<AppLink> links;
  final List<String> screenshots;
  final List<ChangeItem> changelog;
  final bool favorite;

  factory AppDetail.fromJson(Map<String, dynamic> j) => AppDetail(
        summary: AppSummary.fromJson(j),
        description: _s(j['description']),
        updatedOn: _s(j['updated_on']),
        size: _s(j['size']),
        highlights: _sl(j['highlights']),
        links: _ml(j['links'])
            .map((l) => AppLink(kind: _s(l['kind']), label: _s(l['label']), url: _s(l['url'])))
            .toList(),
        screenshots: _sl(j['screenshots']),
        changelog: _ml(j['changelog'])
            .map((c) => ChangeItem(_s(c['version']), _s(c['notes'])))
            .toList(),
        favorite: _b(j['favorite']),
      );
}

class CommentItem {
  CommentItem({
    required this.id,
    required this.user,
    required this.body,
    required this.rating,
    required this.createdAt,
    required this.mine,
  });

  final int id;
  final String user;
  final String body;
  final int rating;
  final int createdAt;
  final bool mine;

  factory CommentItem.fromJson(Map<String, dynamic> j) => CommentItem(
        id: _i(j['id']),
        user: _s(j['user']),
        body: _s(j['body']),
        rating: _i(j['rating']),
        createdAt: _i(j['created_at']),
        mine: _b(j['mine']),
      );
}

class FeedbackItem {
  FeedbackItem({
    required this.id,
    required this.kind,
    required this.message,
    required this.resolved,
    required this.createdAt,
    required this.user,
    required this.app,
  });

  final int id;
  final String kind;
  final String message;
  final bool resolved;
  final int createdAt;
  final String user;
  final String app;

  factory FeedbackItem.fromJson(Map<String, dynamic> j) => FeedbackItem(
        id: _i(j['id']),
        kind: _s(j['kind']),
        message: _s(j['message']),
        resolved: _b(j['resolved']),
        createdAt: _i(j['created_at']),
        user: _s(j['user']),
        app: _s(j['app']),
      );
}

class StaffComment {
  StaffComment({
    required this.id,
    required this.body,
    required this.rating,
    required this.createdAt,
    required this.user,
    required this.app,
  });

  final int id;
  final String body;
  final int rating;
  final int createdAt;
  final String user;
  final String app;

  factory StaffComment.fromJson(Map<String, dynamic> j) => StaffComment(
        id: _i(j['id']),
        body: _s(j['body']),
        rating: _i(j['rating']),
        createdAt: _i(j['created_at']),
        user: _s(j['user']),
        app: _s(j['app']),
      );
}

class AdminUser {
  AdminUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.email,
    required this.role,
    required this.banned,
  });

  final int id;
  final String username;
  final String displayName;
  final String email;
  final String role;
  final bool banned;

  factory AdminUser.fromJson(Map<String, dynamic> j) => AdminUser(
        id: _i(j['id']),
        username: _s(j['username']),
        displayName: _s(j['display_name']),
        email: _s(j['email']),
        role: _s(j['role']),
        banned: _b(j['banned']),
      );
}

/// Helpers used by several screens.
String formatDate(int epochSeconds) {
  if (epochSeconds <= 0) return '';
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  final d = DateTime.fromMillisecondsSinceEpoch(epochSeconds * 1000).toLocal();
  return '${d.day} ${months[d.month - 1]} ${d.year}';
}

List<Map<String, dynamic>> asMapList(dynamic v) => _ml(v);
String asString(dynamic v) => _s(v);
bool asBool(dynamic v) => _b(v);
int asInt(dynamic v) => _i(v);
