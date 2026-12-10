import 'package:flutter/material.dart';

const scheduleEventIcons = <String, ({String label, IconData icon})>{
  'calendar': (label: 'Lịch', icon: Icons.event_outlined),
  'book': (label: 'Học tập', icon: Icons.menu_book_outlined),
  'group': (label: 'Học nhóm', icon: Icons.groups_outlined),
  'assignment': (label: 'Bài tập', icon: Icons.assignment_outlined),
  'school': (label: 'Thi cử', icon: Icons.school_outlined),
};

const scheduleEventColors = <String, String>{
  '#A77751': 'Nâu',
  '#2E6D93': 'Xanh dương',
  '#367451': 'Xanh lá',
  '#755A9A': 'Tím',
  '#AD4C53': 'Đỏ',
};

IconData scheduleEventIcon(String name) =>
    scheduleEventIcons[name]?.icon ?? scheduleEventIcons['calendar']!.icon;

Color? scheduleEventColor(String hex) {
  if (!hex.startsWith('#') || hex.length != 7) return null;
  final rgb = int.tryParse(hex.substring(1), radix: 16);
  return rgb != null && rgb >= 0 ? Color(0xFF000000 | rgb) : null;
}
