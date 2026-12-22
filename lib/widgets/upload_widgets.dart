import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Small purple pill button (Choose, Replace, Change icon).
class PurpleChipButton extends StatelessWidget {
  const PurpleChipButton(this.label, {super.key, required this.onTap, this.icon});

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple]),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Text(label,
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Red text button (Remove, Cancel).
class RedTextButton extends StatelessWidget {
  const RedTextButton(this.label, this.onTap, {super.key});

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(foregroundColor: AppColors.red),
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
    );
  }
}

String fmtBytes(int b) {
  if (b < 1024) return '$b B';
  if (b < 1048576) return '${(b / 1024).round()} KB';
  final mb = b / 1048576;
  return mb >= 100 ? '${mb.round()} MB' : '${mb.toStringAsFixed(1)} MB';
}

/// Upload progress: purple bar with percentage, sent / total and speed.
class UploadProgress extends StatelessWidget {
  const UploadProgress({
    super.key,
    required this.sent,
    required this.total,
    required this.bytesPerSecond,
    required this.onCancel,
  });

  final int sent;
  final int total;
  final double bytesPerSecond;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final frac = total > 0 ? (sent / total).clamp(0.0, 1.0) : 0.0;
    final pct = (frac * 100).round();
    final left = bytesPerSecond > 1 && total > sent
        ? ' · ${_eta(((total - sent) / bytesPerSecond).round())} left'
        : '';
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 6, 6),
      decoration: BoxDecoration(
        color: AppColors.purple.withAlpha(24),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.purple.withAlpha(90)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Uploading  $pct%',
                  style: TextStyle(
                      color: context.kc.ink, fontWeight: FontWeight.w800, fontSize: 15)),
              const Spacer(),
              RedTextButton('Cancel', onCancel),
            ],
          ),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Stack(
              children: [
                Container(height: 10, color: AppColors.purple.withAlpha(45)),
                FractionallySizedBox(
                  widthFactor: frac,
                  child: Container(
                    height: 10,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                          colors: [AppColors.purpleDark, Color(0xFFB794F6)]),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 6),
            child: Text(
              '${fmtBytes(sent)} of ${fmtBytes(total)}'
              '${bytesPerSecond > 1 ? '  ·  ${fmtBytes(bytesPerSecond.round())}/s' : ''}$left',
              style: TextStyle(color: context.kc.muted, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  static String _eta(int s) {
    if (s < 60) return '${s}s';
    final m = s ~/ 60;
    return m < 60 ? '${m}m ${s % 60}s' : '${m ~/ 60}h ${m % 60}m';
  }
}
