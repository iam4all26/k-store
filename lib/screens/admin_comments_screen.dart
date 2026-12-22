import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

class AdminCommentsScreen extends StatefulWidget {
  const AdminCommentsScreen({super.key});

  @override
  State<AdminCommentsScreen> createState() => _AdminCommentsScreenState();
}

class _AdminCommentsScreenState extends State<AdminCommentsScreen> {
  List<StaffComment> _items = [];
  bool _more = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
  }

  Future<void> _load({bool reset = false}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final r = await Api.get('admin_comments',
          query: {'offset': reset ? '0' : '${_items.length}'});
      final list = asMapList(r['comments']).map(StaffComment.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _items = reset ? list : [..._items, ...list];
        _more = asBool(r['more']);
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

  Future<void> _delete(StaffComment c) async {
    if (!await confirm(context, 'Delete comment?', 'It disappears for everyone.',
        yes: 'Delete', danger: true)) {
      return;
    }
    try {
      await Api.post('comment_delete', {'id': c.id});
      if (!mounted) return;
      setState(() => _items = _items.where((x) => x.id != c.id).toList());
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientPage(
      title: 'Comments',
      child: _loading
          ? const LoadingBox()
          : _error != null
              ? ErrorBox(_error!, onRetry: () => _load(reset: true))
              : _items.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      child: Center(
                        child: Text('No comments yet.',
                            style: TextStyle(color: context.kc.muted)),
                      ),
                    )
                  : Column(
                      children: [
                        for (final c in _items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SheetCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text('${c.user} on ${c.app}',
                                            style: TextStyle(
                                                color: context.kc.ink,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                      if (c.rating > 0)
                                        Stars(c.rating.toDouble(), size: 14),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(c.body, style: TextStyle(color: context.kc.ink)),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(formatDate(c.createdAt),
                                            style: TextStyle(
                                                color: context.kc.muted, fontSize: 12)),
                                      ),
                                      TextButton(
                                        onPressed: () => _delete(c),
                                        child: const Text('Delete',
                                            style: TextStyle(color: AppColors.red)),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        if (_more)
                          TextButton(
                            onPressed: () => _load(),
                            child: const Text('Show more'),
                          ),
                      ],
                    ),
    );
  }
}
