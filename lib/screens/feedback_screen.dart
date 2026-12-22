import 'package:flutter/material.dart';

import '../services/api.dart';
import '../widgets/common.dart';
import '../widgets/pill_chip.dart';
import '../widgets/ui.dart';

/// Send a message to the owner. Needs an account (checked before opening).
class FeedbackScreen extends StatefulWidget {
  const FeedbackScreen({super.key, this.appId = 0, this.appName = ''});

  final int appId;
  final String appName;

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  final _text = TextEditingController();
  String _kind = 'idea';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await Api.post('feedback', {
        'message': _text.text.trim(),
        'kind': _kind,
        'app_id': widget.appId,
      });
      if (!mounted) return;
      showMessage(context, 'Thank you. Your message was sent.');
      Navigator.of(context).pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = e.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientPage(
      title: widget.appName.isEmpty ? 'Send feedback' : 'Feedback: ${widget.appName}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final k in const ['idea', 'bug', 'app', 'other'])
                PillChip(
                  k == 'idea'
                      ? 'Idea'
                      : k == 'bug'
                          ? 'Problem'
                          : k == 'app'
                              ? 'Request an app'
                              : 'Other',
                  selected: _kind == k,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _text,
            minLines: 5,
            maxLines: 10,
            maxLength: 2000,
            decoration: fieldDecoration(context, 'Your message'),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          const SizedBox(height: 8),
          GradientButton(
            label: _busy ? 'Sending...' : 'Send',
            icon: Icons.send_rounded,
            onPressed: _busy ? null : _send,
          ),
        ],
      ),
    );
  }
}
