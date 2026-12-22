import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'app_detail_screen.dart';

class StoreScreen extends StatefulWidget {
  const StoreScreen({
    super.key,
    this.title = 'All apps',
    this.category = '',
    this.initialQuery = '',
    this.autofocus = false,
    this.premiumOnly = false,
  });

  final bool premiumOnly;

  final String title;
  final String category;
  final String initialQuery;
  final bool autofocus;

  @override
  State<StoreScreen> createState() => _StoreScreenState();
}

class _StoreScreenState extends State<StoreScreen> {
  List<AppSummary> _apps = [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _search.text = widget.initialQuery;
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.get('apps');
      final list = asMapList(r['apps']).map(AppSummary.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _apps = list;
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

  List<AppSummary> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _apps.where((a) {
      if (widget.category.isNotEmpty && a.category != widget.category) return false;
      if (widget.premiumOnly && !a.premium) return false;
      if (_filter != 'all' && !a.platforms.contains(_filter)) return false;
      if (q.isEmpty) return true;
      return '${a.name} ${a.tagline} ${a.category}'.toLowerCase().contains(q);
    }).toList();
  }

  Widget _chip(String value, String label) {
    final on = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        label: Text(label),
        selected: on,
        onSelected: (_) => setState(() => _filter = value),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final apps = _visible;
    return GradientPage(
      title: widget.title,
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh, color: Colors.white),
          tooltip: 'Refresh',
          onPressed: _loading ? null : _load,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _search,
            autofocus: widget.autofocus,
            onChanged: (_) => setState(() {}),
            decoration: fieldDecoration(context, 'Search apps').copyWith(
              prefixIcon: const Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _chip('all', 'All'),
              _chip('android', 'Android'),
              _chip('windows', 'Windows'),
            ],
          ),
          const SizedBox(height: 8),
          if (_loading)
            const LoadingBox()
          else if (_error != null)
            ErrorBox(_error!, onRetry: _load)
          else if (apps.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  _apps.isEmpty ? 'No apps yet. Check back soon.' : 'No apps match.',
                  style: TextStyle(color: context.kc.muted),
                ),
              ),
            )
          else
            for (final a in apps) _AppCard(app: a),
        ],
      ),
    );
  }
}

class _AppCard extends StatelessWidget {
  const _AppCard({required this.app});

  final AppSummary app;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: FocusTap(
        radius: 18,
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => AppDetailScreen(slug: app.slug, title: app.name),
            ),
          );
        },
        child: SheetCard(
          borderColor: app.featured ? AppColors.purple : null,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIcon(url: app.icon, name: app.name, size: 60),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.name,
                      style: TextStyle(
                        color: context.kc.ink,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (app.tagline.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2, bottom: 6),
                        child: Text(
                          app.tagline,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: context.kc.muted, fontSize: 13),
                        ),
                      ),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        for (final p in app.platforms)
                          TagChip(p == 'android' ? 'Android' : 'Windows'),
                        if (app.status.isNotEmpty)
                          TagChip(app.status, color: statusColor(app.status)),
                        if (app.play) const TagChip('Google Play'),
                        if (app.ratingCount > 0) ...[
                          const Icon(Icons.star_rounded,
                              size: 16, color: Color(0xFFF59E0B)),
                          Text(app.rating.toStringAsFixed(1),
                              style: TextStyle(
                                  color: context.kc.muted, fontSize: 12)),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
