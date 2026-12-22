import 'package:flutter/material.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

const Map<String, String> _kinds = {
  'play': 'Google Play link',
  'apk': 'APK download link',
  'windows': 'Windows download link',
  'testers': 'Testers / group link',
  'website': 'Website',
  'source': 'Source code',
};

/// Add (appId 0) or edit an app. Links and texts only; files are uploaded in the web panel.
class AdminAppEditScreen extends StatefulWidget {
  const AdminAppEditScreen({super.key, required this.appId});

  final int appId;

  @override
  State<AdminAppEditScreen> createState() => _AdminAppEditScreenState();
}

class _AdminAppEditScreenState extends State<AdminAppEditScreen> {
  final _c = <String, TextEditingController>{};
  final _links = <String, TextEditingController>{};
  final _hasFile = <String, bool>{};
  bool _android = true;
  bool _windows = false;
  bool _featured = false;
  bool _published = true;
  String _status = 'beta';
  bool _loading = true;
  bool _busy = false;
  String? _error;

  static const _fields = [
    'name', 'slug', 'tagline', 'description', 'category', 'version',
    'updated_on', 'size', 'highlights', 'changelog',
  ];

  @override
  void initState() {
    super.initState();
    for (final f in _fields) {
      _c[f] = TextEditingController();
    }
    for (final k in _kinds.keys) {
      _links[k] = TextEditingController();
    }
    _load();
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    for (final c in _links.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    if (widget.appId == 0) {
      setState(() => _loading = false);
      return;
    }
    try {
      final r = await Api.get('admin_app', query: {'id': '${widget.appId}'});
      final a = Map<String, dynamic>.from(r['app'] as Map);
      for (final f in _fields) {
        _c[f]!.text = asString(a[f]);
      }
      final plats = (a['platforms'] as List?)?.map((e) => '$e').toList() ?? <String>[];
      final links = a['links'] is Map ? Map<String, dynamic>.from(a['links'] as Map) : <String, dynamic>{};
      for (final k in _kinds.keys) {
        final l = links[k];
        if (l is Map) {
          _links[k]!.text = asString(l['url']);
          _hasFile[k] = asBool(l['has_file']);
        }
      }
      if (!mounted) return;
      setState(() {
        _android = plats.contains('android');
        _windows = plats.contains('windows');
        _featured = asBool(a['featured']);
        _published = asBool(a['published']);
        _status = asString(a['status']);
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

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final body = <String, dynamic>{
      'id': widget.appId,
      for (final f in _fields) f: _c[f]!.text.trim(),
      'platforms': [if (_android) 'android', if (_windows) 'windows'],
      'status': _status,
      'featured': _featured,
      'published': _published,
      'links': {for (final k in _kinds.keys) k: _links[k]!.text.trim()},
    };
    try {
      await Api.post('admin_app_save', body);
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  Future<void> _delete() async {
    if (!await confirm(context, 'Delete this app?',
        'Its page, comments, favorites and uploaded files are removed for good.',
        yes: 'Delete', danger: true)) {
      return;
    }
    try {
      await Api.post('admin_app_delete', {'id': widget.appId});
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Widget _field(String key, String label, {int lines = 1, String? helper}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: _c[key],
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 4,
        decoration: fieldDecoration(context, label, helper: helper),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GradientPage(
      title: widget.appId == 0 ? 'Add an app' : 'Edit app',
      child: _loading
          ? const LoadingBox()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _field('name', 'App name'),
                _field('slug', 'Web name', helper: 'Used in the link, e.g. k-cast. Empty = from the name'),
                _field('tagline', 'Tagline'),
                _field('description', 'Description', lines: 3),
                _field('category', 'Category'),
                Row(
                  children: [
                    Expanded(
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Android'),
                        value: _android,
                        onChanged: (v) => setState(() => _android = v ?? false),
                      ),
                    ),
                    Expanded(
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Windows'),
                        value: _windows,
                        onChanged: (v) => setState(() => _windows = v ?? false),
                      ),
                    ),
                  ],
                ),
                DropdownButtonFormField<String>(
                  value: const ['stable', 'beta', 'new', ''].contains(_status) ? _status : 'stable',
                  decoration: fieldDecoration(context, 'Status'),
                  items: const [
                    DropdownMenuItem(value: 'stable', child: Text('stable')),
                    DropdownMenuItem(value: 'beta', child: Text('beta')),
                    DropdownMenuItem(value: 'new', child: Text('new')),
                    DropdownMenuItem(value: '', child: Text('none')),
                  ],
                  onChanged: (v) => setState(() => _status = v ?? 'stable'),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Featured (shown first)'),
                  value: _featured,
                  onChanged: (v) => setState(() => _featured = v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Published'),
                  subtitle: const Text('Turn off to hide it from the store'),
                  value: _published,
                  onChanged: (v) => setState(() => _published = v),
                ),
                const SizedBox(height: 8),
                const SectionTitle('Buttons'),
                for (final k in _kinds.keys)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextField(
                      controller: _links[k],
                      keyboardType: TextInputType.url,
                      autocorrect: false,
                      decoration: fieldDecoration(context, _kinds[k]!,
                          hint: 'https://...',
                          helper: _hasFile[k] == true
                              ? 'A file is uploaded here (web panel). It is used instead of this link.'
                              : null),
                    ),
                  ),
                const SectionTitle('Details'),
                _field('version', 'Version'),
                _field('updated_on', 'Updated', helper: 'e.g. 21 Dec 2026'),
                _field('size', 'Size', helper: 'e.g. 18 MB'),
                _field('highlights', 'Highlights', lines: 3, helper: 'One per line'),
                _field('changelog', "What's new", lines: 3, helper: 'One per line, optional "version | notes"'),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_error!, style: const TextStyle(color: AppColors.red)),
                  ),
                GradientButton(label: _busy ? 'Saving...' : 'Save', onPressed: _busy ? null : _save),
                if (widget.appId != 0) ...[
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton(
                      onPressed: _delete,
                      child: const Text('Delete this app',
                          style: TextStyle(color: AppColors.red)),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
              ],
            ),
    );
  }
}
