import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Selectable pill in the K-Store purple. No tick mark, no grey default look.
class PillChip extends StatelessWidget {
  const PillChip(this.label, {super.key, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: selected
              ? const LinearGradient(colors: [AppColors.purpleDark, AppColors.purple])
              : null,
          color: selected ? null : context.kc.card,
          border: Border.all(
            color: selected ? Colors.transparent : AppColors.purple.withAlpha(140),
            width: 1.4,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : context.kc.ink,
            fontWeight: FontWeight.w700,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}
