import 'package:flutter/material.dart';

import '../screens/auth_screen.dart';
import '../services/session.dart';
import '../theme/app_theme.dart';
import 'common.dart';

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

/// App icon from the store, or a letter tile when there is none.
class AppIcon extends StatelessWidget {
  const AppIcon({super.key, required this.url, required this.name, this.size = 56});

  final String url;
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final letter = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.26),
        gradient: const LinearGradient(
          colors: [AppColors.purpleDark, AppColors.purple],
        ),
      ),
      child: Text(
        name.isEmpty ? '?' : name.substring(0, 1).toUpperCase(),
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.42,
        ),
      ),
    );
    if (url.isEmpty) return letter;
    return ClipRRect(
      borderRadius: BorderRadius.circular(size * 0.26),
      child: Image.network(
        url,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => letter,
        loadingBuilder: (context, child, progress) =>
            progress == null ? child : letter,
      ),
    );
  }
}

class TagChip extends StatelessWidget {
  const TagChip(this.text, {super.key, this.color});

  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: context.kc.border),
      ),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, color: color ?? context.kc.muted),
      ),
    );
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'stable':
      return AppColors.green;
    case 'beta':
      return const Color(0xFFD97706);
    case 'new':
      return AppColors.purple;
    default:
      return AppColors.muted;
  }
}

class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 16});

  final double value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final full = value.round().clamp(0, 5);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Icon(
            i <= full ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size,
            color: const Color(0xFFF59E0B),
          ),
      ],
    );
  }
}

class LoadingBox extends StatelessWidget {
  const LoadingBox({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 60),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class ErrorBox extends StatelessWidget {
  const ErrorBox(this.message, {super.key, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Icon(Icons.cloud_off_rounded, size: 44, color: context.kc.muted),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: TextStyle(color: context.kc.muted)),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          color: context.kc.ink,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Accounts are optional. When a feature needs one, explain why and offer to sign in.
/// Returns true if the person is signed in afterwards.
Future<bool> requireAccount(BuildContext context, String reason) async {
  if (Session.I.signedIn) return true;
  final go = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: const Icon(Icons.account_circle_outlined,
          color: AppColors.purple, size: 40),
      title: const Text('Account needed'),
      content: Text(
        '$reason\n\nAn account is free and optional. Everything else in the '
        'store works without one.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Not now'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Sign in or create'),
        ),
      ],
    ),
  );
  if (go != true || !context.mounted) return false;
  final ok = await Navigator.of(context).push<bool>(
    MaterialPageRoute<bool>(builder: (_) => const AuthScreen()),
  );
  return ok == true && Session.I.signedIn;
}

Future<bool> confirm(BuildContext context, String title, String text,
    {String yes = 'Yes', bool danger = false}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: danger
              ? FilledButton.styleFrom(backgroundColor: AppColors.red)
              : null,
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r == true;
}

InputDecoration fieldDecoration(BuildContext context, String label,
    {String? hint, String? helper}) {
  OutlineInputBorder border(Color c, [double w = 1.4]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    helperText: helper,
    helperMaxLines: 2,
    helperStyle: TextStyle(color: context.kc.muted, fontSize: 12.5),
    labelStyle: TextStyle(color: context.kc.muted),
    filled: true,
    fillColor: context.kc.card,
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    border: border(context.kc.border),
    enabledBorder: border(context.kc.border),
    focusedBorder: border(AppColors.purple, 2),
  );
}
