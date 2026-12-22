import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'home_screen.dart';
import 'store_screen.dart';

/// Grid of categories found in the store (taken from the apps' Category field).
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final Map<String, int> _counts = {};
  int _total = 0;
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
      final counts = <String, int>{};
      for (final a in list) {
        if (a.category.isNotEmpty) counts[a.category] = (counts[a.category] ?? 0) + 1;
      }
      if (!mounted) return;
      setState(() {
        _counts
          ..clear()
          ..addAll(counts);
        _total = list.length;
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
    final names = _counts.keys.toList()..sort();
    return GradientPage(
      title: 'Categories',
      child: _loading
          ? const LoadingBox()
          : _error != null
              ? ErrorBox(_error!, onRetry: _load)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      runSpacing: 14,
                      children: [
                        CategoryTile(
                          name: 'All',
                          count: _total,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => const StoreScreen(title: 'All apps'),
                          )),
                        ),
                        for (final n in names)
                          CategoryTile(
                            name: n,
                            count: _counts[n] ?? 0,
                            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                              builder: (_) => StoreScreen(title: n, category: n),
                            )),
                          ),
                      ],
                    ),
                    if (names.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 30),
                        child: Text(
                          'Categories appear here once your apps have a Category set.',
                          style: TextStyle(color: context.kc.muted),
                        ),
                      ),
                  ],
                ),
    );
  }
}
