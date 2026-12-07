import 'package:flutter/material.dart';
import 'screens/announcements_screen.dart';
import 'screens/attendance_screen.dart';
import 'screens/box_screen.dart';
import 'screens/chat_screen.dart';
import 'screens/direct_chat_screen.dart';
import 'screens/feedback_screen.dart';
import 'screens/main_shell.dart' show ComingSoon;
import 'screens/resources_screen.dart';
import 'screens/topics_screen.dart';

Widget pageFor(String title) {
  final Widget? body = switch (title) {
    'Топаки' => const TopicsScreen(),
    'Мэдээлэл' => const AnnouncementsScreen(),
    'Chat' => const ChatScreen(),
    'Шууд чат' => const DirectChatScreen(),
    'Crush Box' => const BoxScreen('crush'),
    'Wish Box' => const BoxScreen('wish'),
    'Feedback' => const FeedbackScreen(),
    'Материал' => const ResourcesScreen(),
    'Ирц' => const AttendanceScreen(),
    _ => null,
  };
  if (body == null) return ComingSoon(title);
  return Scaffold(appBar: AppBar(title: Text(title)), body: body);
}