import 'package:flutter/material.dart';

/// Colour and icon for a category, so every screen shows it the same way.
class CategoryStyle {
  const CategoryStyle(this.icon, this.colors);
  final IconData icon;
  final List<Color> colors;

  static CategoryStyle of(String name) {
    switch (name.trim().toLowerCase()) {
      case 'tools':
        return const CategoryStyle(Icons.build_rounded, [Color(0xFF4C2FB8), Color(0xFF8B5CF6)]);
      case 'media':
        return const CategoryStyle(Icons.play_arrow_rounded, [Color(0xFFDC2626), Color(0xFFFB7185)]);
      case 'productivity':
        return const CategoryStyle(Icons.work_rounded, [Color(0xFF15803D), Color(0xFF4ADE80)]);
      case 'games':
        return const CategoryStyle(Icons.sports_esports_rounded, [Color(0xFF1D4ED8), Color(0xFF38BDF8)]);
      case 'lifestyle':
        return const CategoryStyle(Icons.palette_rounded, [Color(0xFFEA580C), Color(0xFFFBBF24)]);
      case 'education':
        return const CategoryStyle(Icons.school_rounded, [Color(0xFF1E3A8A), Color(0xFF3B82F6)]);
      case 'communication':
        return const CategoryStyle(Icons.chat_bubble_rounded, [Color(0xFF6D28D9), Color(0xFFA78BFA)]);
      case 'security':
        return const CategoryStyle(Icons.shield_rounded, [Color(0xFFBE185D), Color(0xFFF472B6)]);
      case 'all':
        return const CategoryStyle(Icons.apps_rounded, [Color(0xFF4C2FB8), Color(0xFF8B5CF6)]);
      default:
        return const CategoryStyle(Icons.widgets_rounded, [Color(0xFF4C2FB8), Color(0xFF8B5CF6)]);
    }
  }
}

/// Rounded gradient square with the category icon.
class CategoryIconBox extends StatelessWidget {
  const CategoryIconBox(this.name, {super.key, this.size = 56});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final s = CategoryStyle.of(name);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.3),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: s.colors,
        ),
        boxShadow: [
          BoxShadow(
            color: s.colors.first.withAlpha(90),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Icon(s.icon, color: Colors.white, size: size * 0.52),
    );
  }
}
