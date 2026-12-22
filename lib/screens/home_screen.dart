import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/category_style.dart';
import '../widgets/ui.dart';
import 'app_detail_screen.dart';
import 'categories_screen.dart';
import 'store_screen.dart';

/// Home tab: header, search, welcome banner, popular apps, categories.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<AppSummary> _apps = [];
  bool _loading = true;
  String? _error;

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

  void _openApp(AppSummary a) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AppDetailScreen(slug: a.slug, title: a.name),
    ));
  }

  void _openStore({String query = '', bool focus = false}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => StoreScreen(initialQuery: query, autofocus: focus),
    ));
  }

  List<AppSummary> get _popular {
    final list = [..._apps];
    list.sort((a, b) {
      final byDl = b.downloads.compareTo(a.downloads);
      return byDl != 0 ? byDl : b.rating.compareTo(a.rating);
    });
    return list.take(10).toList();
  }

  List<String> get _categories {
    final seen = <String>[];
    for (final a in _apps) {
      if (a.category.isNotEmpty && !seen.contains(a.category)) seen.add(a.category);
    }
    return seen;
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      decoration: BoxDecoration(
        gradient: dark ? AppColors.homeDark : AppColors.homeLight,
      ),
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _load,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            children: [
              Row(
                children: [
                  Image.asset('assets/images/logo.png', width: 52, height: 52),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('K Store',
                            style: TextStyle(
                                color: context.kc.ink,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                        Text('All Kainuwa Apps & Softwares',
                            style: TextStyle(color: context.kc.muted, fontSize: 12)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.refresh, color: context.kc.ink),
                    tooltip: 'Refresh',
                    onPressed: _loading ? null : _load,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => _openStore(focus: true),
                child: Container(
                  height: 52,
                  padding: const EdgeInsets.only(left: 14, right: 6),
                  decoration: BoxDecoration(
                    color: context.kc.card,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: context.kc.border),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.search, color: context.kc.muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text('Search apps and softwares...',
                            style: TextStyle(color: context.kc.muted)),
                      ),
                      Container(
                        width: 42,
                        height: 40,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: const LinearGradient(
                              colors: [AppColors.purpleDark, AppColors.purple]),
                        ),
                        child: const Icon(Icons.search, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _Banner(onExplore: _openStore),
              if (_loading) const LoadingBox(),
              if (_error != null) ErrorBox(_error!, onRetry: _load),
              if (!_loading && _error == null && _apps.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Center(
                    child: Text('No apps yet. Check back soon.',
                        style: TextStyle(color: context.kc.muted)),
                  ),
                ),
              if (_apps.isNotEmpty) ...[
                const SizedBox(height: 18),
                _SectionHeader('Popular Apps', onAll: _openStore),
                SizedBox(
                  height: 122,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final a in _popular)
                        GestureDetector(
                          onTap: () => _openApp(a),
                          child: Container(
                            width: 84,
                            margin: const EdgeInsets.only(right: 12),
                            child: Column(
                              children: [
                                AppIcon(url: a.icon, name: a.name, size: 68),
                                const SizedBox(height: 6),
                                Text(a.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: context.kc.ink,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13)),
                                if (a.ratingCount > 0)
                                  Text('${a.rating.toStringAsFixed(1)} ★',
                                      style: const TextStyle(
                                          color: Color(0xFFF59E0B), fontSize: 12)),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (_categories.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _SectionHeader('Categories', onAll: () {
                    Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const CategoriesScreen(),
                    ));
                  }),
                  SizedBox(
                    height: 96,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final c in _categories)
                          CategoryTile(
                            name: c,
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => StoreScreen(title: c, category: c),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
                if (_apps.any((a) => a.premium)) ...[
                  const SizedBox(height: 6),
                  _PremiumBanner(
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => const StoreScreen(
                          title: 'Premium Apps', premiumOnly: true),
                    )),
                  ),
                ],
                const SizedBox(height: 10),
                _SectionHeader('Latest', onAll: _openStore),
                for (final a in _apps.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: GestureDetector(
                      onTap: () => _openApp(a),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.kc.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: context.kc.border),
                        ),
                        child: Row(
                          children: [
                            AppIcon(url: a.icon, name: a.name, size: 48),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(a.name,
                                      style: TextStyle(
                                          color: context.kc.ink,
                                          fontWeight: FontWeight.w700)),
                                  Text(a.tagline,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                          color: context.kc.muted, fontSize: 12)),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(999),
                                gradient: const LinearGradient(colors: [
                                  AppColors.purpleDark,
                                  AppColors.purple
                                ]),
                              ),
                              child: const Text('Get',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {required this.onAll});

  final String title;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(title,
                style: TextStyle(
                    color: context.kc.ink, fontSize: 19, fontWeight: FontWeight.w800)),
          ),
          TextButton(onPressed: onAll, child: const Text('See All →')),
        ],
      ),
    );
  }
}

class _PremiumBanner extends StatelessWidget {
  const _PremiumBanner({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [Color(0xFF2A0F6B), Color(0xFF5B21B6), Color(0xFF7C3AED)],
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.workspace_premium_rounded,
                color: Color(0xFFFFC928), size: 52),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Premium Apps',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 17)),
                  Text('Unlock More Features',
                      style: TextStyle(color: Color(0xFFDDD6FE), fontSize: 13)),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0xFFFFC928),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text('See Premium →',
                  style: TextStyle(
                      color: Color(0xFF2A0F6B),
                      fontWeight: FontWeight.w800,
                      fontSize: 13)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3B1FA8), Color(0xFF7C3AED), Color(0xFFB45309)],
          stops: [0.0, 0.6, 1.2],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Welcome to',
                    style: TextStyle(color: Colors.white, fontSize: 16)),
                const Text('K Store',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Discover the best Kainuwa apps and softwares',
                    style: TextStyle(color: Color(0xFFE9E2FF), fontSize: 13)),
                const SizedBox(height: 12),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFFFB400),
                    foregroundColor: const Color(0xFF2A0F6B),
                  ),
                  onPressed: onExplore,
                  child: const Text('Explore Now →',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          Image.asset('assets/images/logo.png', width: 104, height: 104),
        ],
      ),
    );
  }
}

/// A category chip with an icon. Used on Home and on the Categories screen.
class CategoryTile extends StatelessWidget {
  const CategoryTile({super.key, required this.name, required this.onTap, this.count = 0});

  final String name;
  final VoidCallback onTap;
  final int count;

  static IconData iconFor(String name) {
    switch (name.toLowerCase()) {
      case 'tools':
        return Icons.build_rounded;
      case 'media':
        return Icons.play_circle_fill_rounded;
      case 'productivity':
        return Icons.work_rounded;
      case 'games':
        return Icons.sports_esports_rounded;
      case 'security':
        return Icons.shield_rounded;
      case 'communication':
        return Icons.chat_bubble_rounded;
      case 'education':
        return Icons.school_rounded;
      case 'lifestyle':
        return Icons.favorite_rounded;
      default:
        return Icons.apps_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 84,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            CategoryIconBox(name, size: 62),
            const SizedBox(height: 6),
            Text(name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: context.kc.ink, fontWeight: FontWeight.w600, fontSize: 13)),
            if (count > 0)
              Text('$count', style: TextStyle(color: context.kc.muted, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
