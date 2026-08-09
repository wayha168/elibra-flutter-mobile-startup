import 'package:flutter/material.dart';

/// Material icon for a category name / slug when no image is available.
IconData categoryIconFor(String nameOrSlug) {
  final n = nameOrSlug.trim().toLowerCase();
  if (n.isEmpty || n == 'all') return Icons.apps_rounded;
  if (n.contains('fiction') || n.contains('novel') || n.contains('story')) {
    return Icons.auto_stories_rounded;
  }
  if (n.contains('program') ||
      n.contains('code') ||
      n.contains('software') ||
      n.contains('tech')) {
    return Icons.code_rounded;
  }
  if (n.contains('science') || n.contains('math') || n.contains('physics')) {
    return Icons.science_outlined;
  }
  if (n.contains('business') || n.contains('finance') || n.contains('economy')) {
    return Icons.business_center_outlined;
  }
  if (n.contains('history') || n.contains('bio')) {
    return Icons.history_edu_outlined;
  }
  if (n.contains('art') || n.contains('design') || n.contains('photo')) {
    return Icons.palette_outlined;
  }
  if (n.contains('food') || n.contains('cook') || n.contains('recipe')) {
    return Icons.restaurant_rounded;
  }
  if (n.contains('event') || n.contains('travel')) {
    return Icons.event_rounded;
  }
  if (n.contains('cosmetic') || n.contains('beauty') || n.contains('health')) {
    return Icons.spa_outlined;
  }
  if (n.contains('fashion') || n.contains('style')) {
    return Icons.checkroom_rounded;
  }
  if (n.contains('educat') || n.contains('school') || n.contains('learn')) {
    return Icons.school_outlined;
  }
  if (n.contains('kids') || n.contains('children') || n.contains('child')) {
    return Icons.child_care_rounded;
  }
  if (n.contains('music') || n.contains('audio')) {
    return Icons.music_note_rounded;
  }
  if (n.contains('sport') || n.contains('fitness')) {
    return Icons.sports_soccer_rounded;
  }
  if (n.contains('mystery') || n.contains('crime')) {
    return Icons.psychology_outlined;
  }
  if (n.contains('self') || n.contains('life')) {
    return Icons.self_improvement_outlined;
  }
  return Icons.menu_book_rounded;
}
