import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kstore_native/kstore_native.dart';

import '../config.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/apk_button.dart';
import '../widgets/cached_picture.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'feedback_screen.dart';

class AppDetailScreen extends StatefulWidget {
  const AppDetailScreen({super.key, required this.slug, required this.title});

  final String slug;
  final String title;

  @override
  State<AppDetailScreen> createState() => _AppDetailScreenState();
}

class _AppDetailScreenState extends State<AppDetailScreen> {
  AppDetail? _app;
  List<CommentItem> _comments = [];
  bool _moreComments = false;
  bool _loading = true;
  String? _error;
  bool _favorite = false;
  bool _moreAbout = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.get('app', query: {'slug': widget.slug});
      final app = AppDetail.fromJson(r);
      List<CommentItem> comments = [];
      bool more = false;
      try {
        final c = await Api.get('comments', query: {'app_id': '${app.summary.id}'});
        comments = asMapList(c['comments']).map(CommentItem.fromJson).toList();
        more = asBool(c['more']);
      } on ApiException {
        // The app still shows without comments.
      }
      if (!mounted) return;
      setState(() {
        _app = app;
        _favorite = app.favorite;
        _comments = comments;
        _moreComments = more;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _loadMoreComments() async {
    final app = _app;
    if (app == null) return;
    try {
      final c = await Api.get('comments', query: {
        'app_id': '${app.summary.id}',
        'offset': '${_comments.length}',
      });
      final more = asMapList(c['comments']).map(CommentItem.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _comments = [..._comments, ...more];
        _moreComments = asBool(c['more']);
      });
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _toggleFavorite() async {
    final app = _app;
    if (app == null) return;
    if (!await requireAccount(context, 'Sign in to save favorites.')) return;
    final want = !_favorite;
    try {
      await Api.post('favorite', {'app_id': app.summary.id, 'on': want});
      if (!mounted) return;
      setState(() => _favorite = want);
      AppBus.favorites.value++;
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _share() async {
    final url = '${AppConfig.baseUrl}/app.php?slug=${widget.slug}';
    await Clipboard.setData(ClipboardData(text: url));
    if (mounted) showMessage(context, 'Link copied');
  }

  Future<void> _open(AppLink link) async {
    final ok = await KStoreNative.openUrl(link.url);
    if (!ok && mounted) showMessage(context, 'Could not open the link.');
  }

  Future<void> _writeComment() async {
    final app = _app;
    if (app == null) return;
    if (!await requireAccount(context, 'Sign in to write a comment.')) return;
    if (!mounted) return;
    final posted = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _CommentSheet(appId: app.summary.id),
    );
    if (posted == true) _load();
  }

  Future<void> _deleteComment(CommentItem c) async {
    if (!await confirm(context, 'Delete comment?', 'This cannot be undone.',
        yes: 'Delete', danger: true)) {
      return;
    }
    try {
      await Api.post('comment_delete', {'id': c.id});
      if (!mounted) return;
      setState(() => _comments = _comments.where((x) => x.id != c.id).toList());
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = _app;
    return GradientPage(
      title: 'App Details',
      actions: [
        if (app != null) ...[
          IconButton(
            icon: Icon(_favorite ? Icons.favorite : Icons.favorite_border,
                color: _favorite ? const Color(0xFFFF8FA3) : Colors.white),
            tooltip: 'Favorite',
            onPressed: _toggleFavorite,
          ),
          IconButton(
            icon: const Icon(Icons.share, color: Colors.white),
            tooltip: 'Copy link',
            onPressed: _share,
          ),
        ],
      ],
      child: _loading
          ? const LoadingBox()
          : _error != null || app == null
              ? ErrorBox(_error ?? 'Could not load this app.', onRetry: _load)
              : _body(app),
    );
  }

  Widget _pill(String text, Color? color) {
    final c = color ?? AppColors.purple;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.withAlpha(150), width: 1.3),
      ),
      child: Text(text,
          style: TextStyle(
              color: color ?? context.kc.ink, fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }

  Widget _body(AppDetail app) {
    final s = app.summary;
    final plats = s.platforms;
    final hasPlay = app.links.any((l) => l.kind == 'play');
    final ordered = [
      ...app.links.where((l) => l.kind == 'apk'),
      ...app.links.where((l) => l.kind != 'apk'),
    ];
    final facts = <List<String>>[
      ['Version', s.version],
      ['Updated', app.updatedOn],
      ['Size', app.size],
      ['Downloads', s.downloads > 0 ? '${s.downloads}' : ''],
    ].where((f) => f[1].isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppIcon(url: s.icon, name: s.name, size: 84),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      style: TextStyle(
                          color: context.kc.ink,
                          fontSize: 23,
                          fontWeight: FontWeight.w800)),
                  Text('Kainuwa Apps', style: TextStyle(color: context.kc.muted)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded, size: 19, color: Color(0xFFFFB800)),
                      const SizedBox(width: 3),
                      Text(s.ratingCount > 0 ? s.rating.toStringAsFixed(1) : 'New',
                          style: TextStyle(
                              color: context.kc.ink, fontWeight: FontWeight.w800)),
                      if (s.ratingCount > 0)
                        Text('  (${s.ratingCount} review${s.ratingCount == 1 ? '' : 's'})',
                            style: TextStyle(color: context.kc.muted, fontSize: 12.5)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Wrap(spacing: 8, runSpacing: 8, children: [
          if (s.premium) _pill('Premium', const Color(0xFFD99A00)),
          if (s.category.isNotEmpty) _pill(s.category, null),
          for (final p in plats) _pill(p == 'android' ? 'Android' : 'Windows', null),
          if (s.status.isNotEmpty) _pill(s.status, statusColor(s.status)),
        ]),
        const SizedBox(height: 18),
        for (var i = 0; i < ordered.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: ordered[i].kind == 'apk'
                ? ApkButton(app: app, link: ordered[i])
                : i == 0
                    ? GradientButton(
                        label: ordered[i].label,
                        icon: _linkIcon(ordered[i].kind),
                        onPressed: () => _open(ordered[i]),
                      )
                    : SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: OutlinedButton.icon(
                          icon: Icon(_linkIcon(ordered[i].kind)),
                          label: Text(ordered[i].label),
                          onPressed: () => _open(ordered[i]),
                        ),
                      ),
          ),
        if (app.screenshots.isNotEmpty) ...[
          const SizedBox(height: 8),
          SizedBox(
            height: 230,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final u in app.screenshots)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CachedPicture(
                        url: u,
                        height: 230,
                        placeholder: Container(
                          width: 120,
                          height: 230,
                          color: AppColors.purple.withAlpha(30),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (s.tagline.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(s.tagline,
              style: TextStyle(
                  color: context.kc.ink, fontWeight: FontWeight.w700, fontSize: 15)),
        ],
        if (app.description.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionTitle('About this app'),
          Text(app.description,
              maxLines: _moreAbout ? null : 4,
              overflow: _moreAbout ? TextOverflow.visible : TextOverflow.ellipsis,
              style: TextStyle(color: context.kc.ink, height: 1.4)),
          if (app.description.length > 160)
            GestureDetector(
              onTap: () => setState(() => _moreAbout = !_moreAbout),
              child: Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(_moreAbout ? 'Less' : 'More...',
                    style: const TextStyle(
                        color: AppColors.purple, fontWeight: FontWeight.w800)),
              ),
            ),
        ],
        if (facts.isNotEmpty) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: context.kc.card,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: context.kc.border, width: 1.5),
            ),
            child: Row(
              children: [
                for (var i = 0; i < facts.length; i++) ...[
                  if (i > 0)
                    Container(width: 1, height: 30, color: context.kc.border),
                  Expanded(
                    child: Column(
                      children: [
                        Text(facts[i][1],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                color: context.kc.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5)),
                        const SizedBox(height: 2),
                        Text(facts[i][0],
                            style: TextStyle(color: context.kc.muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        if (app.highlights.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionTitle('Highlights'),
          for (final h in app.highlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 6, right: 10),
                    child: Icon(Icons.circle, size: 7, color: AppColors.purple),
                  ),
                  Expanded(child: Text(h, style: TextStyle(color: context.kc.ink))),
                ],
              ),
            ),
        ],
        if (app.changelog.isNotEmpty) ...[
          const SizedBox(height: 12),
          SheetCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SectionTitle("What's new"),
                for (final c in app.changelog)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      c.version.isEmpty ? c.notes : '${c.version}: ${c.notes}',
                      style: TextStyle(color: context.kc.ink),
                    ),
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (plats.contains('android') && !hasPlay)
          const PreviewNote(
              'This app is installed by K-Store itself, not by Google Play. If Android asks, allow K-Store to install apps.'),
        if (plats.contains('windows')) ...[
          const SizedBox(height: 8),
          const PreviewNote(
              'Windows: the installer may not be code-signed, so SmartScreen can warn you. Choose "More info" then "Run anyway" if you trust it.'),
        ],
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(child: SectionTitle('Comments (${_comments.length}${_moreComments ? '+' : ''})')),
            if (s.ratingCount > 0) ...[
              Stars(s.rating),
              const SizedBox(width: 6),
              Text('${s.rating.toStringAsFixed(1)} (${s.ratingCount})',
                  style: TextStyle(color: context.kc.muted, fontSize: 13)),
            ],
          ],
        ),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Write a comment'),
            onPressed: _writeComment,
          ),
        ),
        const SizedBox(height: 10),
        if (_comments.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text('No comments yet.', style: TextStyle(color: context.kc.muted)),
          ),
        for (final c in _comments)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SheetCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(c.user,
                            style: TextStyle(
                                color: context.kc.ink,
                                fontWeight: FontWeight.w700)),
                      ),
                      if (c.rating > 0) Stars(c.rating.toDouble(), size: 14),
                      if (c.mine || Session.I.isStaff)
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          icon: Icon(Icons.delete_outline,
                              size: 20, color: context.kc.muted),
                          onPressed: () => _deleteComment(c),
                        ),
                    ],
                  ),
                  Text(c.body, style: TextStyle(color: context.kc.ink)),
                  const SizedBox(height: 4),
                  Text(formatDate(c.createdAt),
                      style: TextStyle(color: context.kc.muted, fontSize: 12)),
                ],
              ),
            ),
          ),
        if (_moreComments)
          Center(
            child: TextButton(
              onPressed: _loadMoreComments,
              child: const Text('Show more comments'),
            ),
          ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            icon: const Icon(Icons.feedback_outlined),
            label: const Text('Send feedback about this app'),
            onPressed: () async {
              if (!await requireAccount(context, 'Sign in to send feedback.')) return;
              if (!mounted) return;
              Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => FeedbackScreen(appId: s.id, appName: s.name),
              ));
            },
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  IconData _linkIcon(String kind) {
    switch (kind) {
      case 'play':
        return Icons.shop_rounded;
      case 'apk':
        return Icons.android;
      case 'windows':
        return Icons.desktop_windows_outlined;
      case 'testers':
        return Icons.group_add_outlined;
      case 'source':
        return Icons.code;
      default:
        return Icons.open_in_new;
    }
  }
}

class _CommentSheet extends StatefulWidget {
  const _CommentSheet({required this.appId});

  final int appId;

  @override
  State<_CommentSheet> createState() => _CommentSheetState();
}

class _CommentSheetState extends State<_CommentSheet> {
  final _text = TextEditingController();
  int _rating = 0;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.post('comment', {
        'app_id': widget.appId,
        'body': _text.text.trim(),
        'rating': _rating,
      });
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Write a comment'),
          Row(
            children: [
              for (var i = 1; i <= 5; i++)
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(
                    i <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: const Color(0xFFF59E0B),
                    size: 32,
                  ),
                  onPressed: () => setState(() => _rating = i == _rating ? 0 : i),
                ),
            ],
          ),
          TextField(
            controller: _text,
            minLines: 3,
            maxLines: 6,
            maxLength: 1000,
            decoration: fieldDecoration(context, 'Your comment'),
          ),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 8),
          GradientButton(
            label: _busy ? 'Posting...' : 'Post',
            onPressed: _busy ? null : _post,
          ),
        ],
      ),
    );
  }
}
