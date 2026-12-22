import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/category_style.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';
import 'store_screen.dart';

/// Categories found in the store (taken from the apps' Category field).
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

  void _open(String title, {String? category}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => StoreScreen(title: title, category: category ?? ''),
    ));
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: selected
                ? const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple])
                : null,
            color: selected ? null : context.kc.card,
            border: Border.all(color: selected ? Colors.transparent : context.kc.border),
          ),
          child: Text(label,
              style: TextStyle(
                  color: selected ? Colors.white : context.kc.ink,
                  fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }

  Widget _card(String name, int count, double width) {
    return SizedBox(
      width: width,
      child: GestureDetector(
        onTap: () => _open(name, category: name),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: context.kc.card,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: context.kc.border, width: 1.5),
          ),
          child: Row(
            children: [
              CategoryIconBox(name, size: 52),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: context.kc.ink,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                    Text(count == 1 ? '1 app' : '$count apps',
                        style: TextStyle(color: context.kc.muted, fontSize: 12.5)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.kc.muted, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _explore() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF2A0F6B), Color(0xFF5B21B6), Color(0xFF7C3AED)],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Explore More Categories',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w800, fontSize: 17)),
                const SizedBox(height: 4),
                const Text('Find exactly what you need',
                    style: TextStyle(color: Color(0xFFDDD6FE), fontSize: 13)),
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => _open('All apps'),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFC928),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text('Browse Now  →',
                        style: TextStyle(
                            color: Color(0xFF2A0F6B), fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.rocket_launch_rounded, color: Color(0xFFFFC928), size: 64),
        ],
      ),
    );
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
              : LayoutBuilder(builder: (context, box) {
                  final w = (box.maxWidth - 12) / 2;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            _chip('All', true, () => _open('All apps')),
                            for (final n in names) _chip(n, false, () => _open(n, category: n)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          _card('All', _total, w),
                          for (final n in names) _card(n, _counts[n] ?? 0, w),
                        ],
                      ),
                      if (names.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: Text(
                            'Categories appear here once your apps have a Category set.',
                            style: TextStyle(color: context.kc.muted),
                          ),
                        ),
                      const SizedBox(height: 18),
                      _explore(),
                      const SizedBox(height: 12),
                    ],
                  );
                }),
    );
  }
}
