import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'app_detail_screen.dart';
import 'auth_screen.dart';

class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  List<AppSummary> _apps = [];
  bool _loading = false;
  String? _error;
  bool _wasSignedIn = false;
  bool _apps0 = true; // true = Android apps, false = Windows software

  @override
  void initState() {
    super.initState();
    Session.I.addListener(_onSession);
    AppBus.favorites.addListener(_load);
    _wasSignedIn = Session.I.signedIn;
    if (_wasSignedIn) _load();
  }

  @override
  void dispose() {
    Session.I.removeListener(_onSession);
    AppBus.favorites.removeListener(_load);
    super.dispose();
  }

  void _onSession() {
    final now = Session.I.signedIn;
    if (now != _wasSignedIn) {
      _wasSignedIn = now;
      if (now) {
        _load();
      } else if (mounted) {
        setState(() => _apps = []);
      }
    }
  }

  Future<void> _load() async {
    if (!Session.I.signedIn) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = await Api.get('favorites');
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

  Future<void> _remove(AppSummary a) async {
    try {
      await Api.post('favorite', {'app_id': a.id, 'on': false});
      AppBus.favorites.value++;
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  void _openApp(AppSummary a) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => AppDetailScreen(slug: a.slug, title: a.name)),
    );
  }

  Widget _segment(String label, bool selected, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: selected
                ? const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple])
                : null,
          ),
          child: Text(label,
              style: TextStyle(
                  color: selected ? Colors.white : context.kc.ink,
                  fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _row(AppSummary a) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: () => _openApp(a),
        child: SheetCard(
          padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
          child: Row(
            children: [
              AppIcon(url: a.icon, name: a.name, size: 54),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.kc.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 16)),
                    if (a.tagline.isNotEmpty)
                      Text(a.tagline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: context.kc.muted, fontSize: 13)),
                    if (a.ratingCount > 0)
                      Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 16, color: Color(0xFFFFB800)),
                          const SizedBox(width: 3),
                          Text(a.rating.toStringAsFixed(1),
                              style: TextStyle(
                                  color: context.kc.ink,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13)),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 36,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.purpleDark,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  ),
                  onPressed: () => _openApp(a),
                  child: const Text('Open'),
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: context.kc.muted),
                onSelected: (v) {
                  if (v == 'remove') _remove(a);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'remove', child: Text('Remove from favorites')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = Session.I.signedIn;
    final shown = _apps
        .where((a) => a.platforms.contains(_apps0 ? 'android' : 'windows'))
        .toList();
    return GradientPage(
      title: 'Favorites',
      child: !signedIn
          ? Column(
              children: [
                const SizedBox(height: 30),
                Icon(Icons.favorite_border, size: 56, color: context.kc.muted),
                const SizedBox(height: 12),
                Text(
                  'Sign in to save your favorite apps and find them here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.kc.muted),
                ),
                const SizedBox(height: 18),
                GradientButton(
                  label: 'Sign in or create account',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<bool>(builder: (_) => const AuthScreen()),
                  ),
                ),
              ],
            )
          : _loading
              ? const LoadingBox()
              : _error != null
                  ? ErrorBox(_error!, onRetry: _load)
                  : Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            color: context.kc.card,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: context.kc.border),
                          ),
                          child: Row(
                            children: [
                              _segment('Apps', _apps0, () => setState(() => _apps0 = true)),
                              _segment('Softwares', !_apps0, () => setState(() => _apps0 = false)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (shown.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 40),
                            child: Center(
                              child: Text(
                                _apps.isEmpty
                                    ? 'No favorites yet. Tap the heart on an app.'
                                    : 'Nothing here yet in this list.',
                                style: TextStyle(color: context.kc.muted),
                              ),
                            ),
                          )
                        else
                          for (final a in shown) _row(a),
                      ],
                    ),
    );
  }
}
