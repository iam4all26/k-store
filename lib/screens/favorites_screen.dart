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

  @override
  Widget build(BuildContext context) {
    final signedIn = Session.I.signedIn;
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
                  : _apps.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Center(
                            child: Text(
                              'No favorites yet. Tap the heart on an app.',
                              style: TextStyle(color: context.kc.muted),
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            for (final a in _apps)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: FocusTap(
                                  radius: 18,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => AppDetailScreen(
                                          slug: a.slug, title: a.name),
                                    ),
                                  ),
                                  child: SheetCard(
                                    child: Row(
                                      children: [
                                        AppIcon(url: a.icon, name: a.name, size: 52),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(a.name,
                                                  style: TextStyle(
                                                      color: context.kc.ink,
                                                      fontWeight: FontWeight.w800,
                                                      fontSize: 16)),
                                              Text(a.tagline,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                      color: context.kc.muted,
                                                      fontSize: 13)),
                                            ],
                                          ),
                                        ),
                                        const Icon(Icons.favorite,
                                            color: AppColors.red),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
    );
  }
}
