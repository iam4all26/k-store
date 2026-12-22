import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

class AdminFeedbackScreen extends StatefulWidget {
  const AdminFeedbackScreen({super.key});

  @override
  State<AdminFeedbackScreen> createState() => _AdminFeedbackScreenState();
}

class _AdminFeedbackScreenState extends State<AdminFeedbackScreen> {
  List<FeedbackItem> _items = [];
  bool _all = false;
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
      final r = await Api.get('admin_feedback', query: {'status': _all ? 'all' : 'open'});
      final list = asMapList(r['feedback']).map(FeedbackItem.fromJson).toList();
      if (!mounted) return;
      setState(() {
        _items = list;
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

  Future<void> _resolve(FeedbackItem f, bool done) async {
    try {
      await Api.post('admin_feedback_resolve', {'id': f.id, 'resolved': done});
      _load();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  String _kindLabel(String k) {
    switch (k) {
      case 'bug':
        return 'Problem';
      case 'idea':
        return 'Idea';
      case 'app':
        return 'App request';
      default:
        return 'Other';
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientPage(
      title: 'Feedback inbox',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Show finished messages too'),
            value: _all,
            onChanged: (v) {
              setState(() => _all = v);
              _load();
            },
          ),
          if (_loading)
            const LoadingBox()
          else if (_error != null)
            ErrorBox(_error!, onRetry: _load)
          else if (_items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Text('Nothing here.', style: TextStyle(color: context.kc.muted)),
              ),
            )
          else
            for (final f in _items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: SheetCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          TagChip(_kindLabel(f.kind)),
                          if (f.app.isNotEmpty) TagChip(f.app),
                          if (f.resolved)
                            const TagChip('Done', color: AppColors.green),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(f.message, style: TextStyle(color: context.kc.ink)),
                      const SizedBox(height: 6),
                      Text('${f.user} · ${formatDate(f.createdAt)}',
                          style: TextStyle(color: context.kc.muted, fontSize: 12)),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () => _resolve(f, !f.resolved),
                          child: Text(f.resolved ? 'Reopen' : 'Mark as done'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
