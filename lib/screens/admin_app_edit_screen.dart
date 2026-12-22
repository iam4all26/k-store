import 'dart:io';

import 'package:flutter/material.dart';
import 'package:kstore_native/kstore_native.dart';

import '../models/models.dart';
import '../services/api.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/pill_chip.dart';
import '../widgets/upload_widgets.dart';
import '../widgets/ui.dart';

const Map<String, String> _kinds = {
  'play': 'Google Play link',
  'apk': 'APK download link',
  'windows': 'Windows download link',
  'testers': 'Testers / group link',
  'website': 'Website',
  'source': 'Source code',
};

/// Add (appId 0) or edit an app: texts, links, icon and downloadable files.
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
  bool _premium = false;
  bool _published = true;
  String _status = 'beta';
  bool _loading = true;
  bool _busy = false;
  String? _error;
  late int _id = widget.appId;
  String _iconUrl = '';
  String _name = '';
  final _fileName = <String, String>{};
  String? _uploading; // 'icon', 'apk' or 'windows' while a file is going up
  int _sent = 0;
  int _total = 0;
  double _speed = 0;
  UploadCancel? _cancel;

  static const _fields = [
    'name', 'slug', 'tagline', 'description', 'category', 'version',
    'updated_on', 'size', 'highlights', 'changelog', 'package', 'version_code',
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
    if (_id == 0) {
      setState(() => _loading = false);
      return;
    }
    try {
      final r = await Api.get('admin_app', query: {'id': '$_id'});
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
          _fileName[k] = asString(l['file_name']);
        }
      }
      _iconUrl = asString(a['icon']);
      _name = asString(a['name']);
      if (!mounted) return;
      setState(() {
        _android = plats.contains('android');
        _windows = plats.contains('windows');
        _featured = asBool(a['featured']);
        _premium = asBool(a['premium']);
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
      'id': _id,
      for (final f in _fields) f: _c[f]!.text.trim(),
      'platforms': [if (_android) 'android', if (_windows) 'windows'],
      'status': _status,
      'featured': _featured,
      'premium': _premium,
      'published': _published,
      'links': {for (final k in _kinds.keys) k: _links[k]!.text.trim()},
    };
    try {
      final r = await Api.post('admin_app_save', body);
      if (!mounted) return;
      if (_id == 0) {
        // New app: stay here so the icon and files can be added now.
        setState(() {
          _id = asInt(r['id']);
          _name = _c['name']!.text.trim();
          _busy = false;
        });
        showMessage(context, 'Saved. You can now add the icon and files.');
        return;
      }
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
      await Api.post('admin_app_delete', {'id': _id});
      if (!mounted) return;
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    }
  }

  Future<void> _upload(String kind) async {
    if (_uploading != null) return;
    final types = kind == 'icon'
        ? ['image/png', 'image/jpeg', 'image/webp']
        : kind == 'apk'
            ? ['application/vnd.android.package-archive', 'application/octet-stream']
            : <String>[];
    final f = await KStoreNative.pickFile(types);
    if (f == null || f.path.isEmpty) return;
    setState(() {
      _uploading = kind;
      _sent = 0;
      _total = f.size;
      _speed = 0;
      _error = null;
      _cancel = UploadCancel();
    });
    final started = DateTime.now();
    try {
      if (kind == 'icon') {
        final r = await Api.upload(
          'admin_app_upload',
          fields: {'id': '$_id', 'kind': kind},
          filePath: f.path,
          fileName: f.name,
        );
        if (!mounted) return;
        setState(() => _iconUrl = asString(r['icon']));
        showMessage(context, 'Icon updated.');
      } else {
        final r = await Api.uploadChunked(
          appId: _id,
          kind: kind,
          filePath: f.path,
          fileName: f.name,
          cancel: _cancel,
          onProgress: (sent, total) {
            final secs = DateTime.now().difference(started).inMilliseconds / 1000;
            if (mounted) {
              setState(() {
                _sent = sent;
                _total = total;
                _speed = secs > 0.5 ? sent / secs : 0;
              });
            }
          },
        );
        if (!mounted) return;
        setState(() {
          _hasFile[kind] = true;
          _fileName[kind] = asString(r['file_name']);
          if (_c['size']!.text.trim().isEmpty) _c['size']!.text = asString(r['size']);
        });
        showMessage(context, 'File uploaded.');
      }
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      try {
        File(f.path).deleteSync();
      } catch (_) {}
      if (mounted) {
        setState(() {
          _uploading = null;
          _cancel = null;
        });
      }
    }
  }

  Future<void> _removeUpload(String kind) async {
    if (_uploading != null) return;
    if (!await confirm(context, 'Remove this file?',
        'It is deleted from the store. You can upload another one.',
        yes: 'Remove', danger: true)) {
      return;
    }
    setState(() => _uploading = kind);
    try {
      final r = await Api.upload('admin_app_upload',
          fields: {'id': '$_id', 'kind': kind, 'remove': '1'});
      if (!mounted) return;
      setState(() {
        if (kind == 'icon') {
          _iconUrl = asString(r['icon']);
        } else {
          _hasFile[kind] = false;
          _fileName[kind] = '';
        }
      });
    } on ApiException catch (e) {
      if (mounted) showMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _uploading = null);
    }
  }

  Widget _filesBlock() {
    if (_id == 0) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Text('Save the app once, then you can add its icon and files here.',
            style: TextStyle(fontSize: 13, color: context.kc.muted)),
      );
    }
    final idle = _uploading == null;
    Widget fileRow(String kind, String label) {
      final has = _hasFile[kind] == true;
      final busy = _uploading == kind && kind != 'icon';
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label,
                          style: TextStyle(
                              color: context.kc.ink, fontWeight: FontWeight.w800)),
                      Text(has ? (_fileName[kind] ?? 'uploaded') : 'No file uploaded',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: context.kc.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                if (!busy) ...[
                  if (has) RedTextButton('Remove', idle ? () => _removeUpload(kind) : null),
                  PurpleChipButton(has ? 'Replace' : 'Choose',
                      onTap: idle ? () => _upload(kind) : null),
                ],
              ],
            ),
            if (busy) ...[
              const SizedBox(height: 8),
              UploadProgress(
                sent: _sent,
                total: _total,
                bytesPerSecond: _speed,
                onCancel: () => _cancel?.cancelled = true,
              ),
            ],
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Icon and files'),
        Row(
          children: [
            AppIcon(url: _iconUrl, name: _name, size: 64),
            const SizedBox(width: 14),
            Expanded(
              child: _uploading == 'icon'
                  ? const Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: LinearProgressIndicator(minHeight: 8),
                    )
                  : Wrap(
                      spacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        PurpleChipButton(_iconUrl.isEmpty ? 'Choose icon' : 'Change icon',
                            onTap: idle ? () => _upload('icon') : null),
                        if (_iconUrl.isNotEmpty)
                          RedTextButton('Remove', idle ? () => _removeUpload('icon') : null),
                      ],
                    ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text('Icon: square PNG, JPG or WebP.',
            style: TextStyle(fontSize: 12.5, color: context.kc.muted)),
        const SizedBox(height: 14),
        fileRow('apk', 'Android APK'),
        fileRow('windows', 'Windows file (.exe .msi .zip)'),
        const SizedBox(height: 6),
      ],
    );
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
      title: _id == 0 ? 'Add an app' : 'Edit app',
      child: _loading
          ? const LoadingBox()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _filesBlock(),
                _field('name', 'App name'),
                _field('slug', 'Web name', helper: 'Used in the link, e.g. k-cast. Empty = from the name'),
                _field('tagline', 'Tagline'),
                _field('description', 'Description', lines: 3),
                _field('category', 'Category'),
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Wrap(
                    spacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text('Platforms',
                          style: TextStyle(
                              color: context.kc.ink, fontWeight: FontWeight.w800)),
                      PillChip('Android',
                          selected: _android,
                          onTap: () => setState(() => _android = !_android)),
                      PillChip('Windows',
                          selected: _windows,
                          onTap: () => setState(() => _windows = !_windows)),
                    ],
                  ),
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
                  title: const Text('Premium'),
                  subtitle: const Text('Listed under Premium Apps on the home page'),
                  value: _premium,
                  onChanged: (v) => setState(() => _premium = v),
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
                              ? 'A file is uploaded above. It is used instead of this link.'
                              : null),
                    ),
                  ),
                const SectionTitle('Details'),
                _field('version', 'Version'),
                _field('updated_on', 'Updated', helper: 'e.g. 21 Dec 2026'),
                _field('size', 'Size', helper: 'e.g. 18 MB'),
                _field('package', 'Android package name',
                    helper: 'e.g. com.kainuwa.cast. Needed for Install / Update / Open'),
                _field('version_code', 'Build number',
                    helper: 'Whole number. Raise it with every release so phones see the update'),
                _field('highlights', 'Highlights', lines: 3, helper: 'One per line'),
                _field('changelog', "What's new", lines: 3, helper: 'One per line, optional "version | notes"'),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(_error!, style: const TextStyle(color: AppColors.red)),
                  ),
                GradientButton(label: _busy ? 'Saving...' : 'Save', onPressed: _busy ? null : _save),
                if (_id != 0) ...[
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
