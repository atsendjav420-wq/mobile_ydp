import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'theme.dart';

Color roleColor(String r) => r == 'faci' ? kOrange : r == 'admin' ? Colors.red : kTeal;
String roleLabel(String r) => r == 'faci' ? 'Фаси' : r == 'admin' ? 'Админ' : 'Сурагч';

Widget avatar(String name, String role, {double size = 40, bool online = false}) => Stack(children: [
      CircleAvatar(
        radius: size / 2,
        backgroundColor: roleColor(role),
        child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(),
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
      ),
      if (online)
        Positioned(
          right: 0, bottom: 0,
          child: Container(
            width: 13, height: 13,
            decoration: BoxDecoration(
              color: Colors.green, shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
    ]);

/// Мессежийн бөмбөлөг. Удаан дарвал "хариулах".
Widget chatBubble({
  required bool mine,
  required String senderRole,
  required String text,
  required DateTime time,
  String? name,
  String? replyName,
  String? replyText,
  VoidCallback? onReply,
}) {
  final c = roleColor(senderRole);
  return Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: GestureDetector(
      onLongPress: onReply,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 300),
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: mine ? c : (senderRole == 'student' ? Colors.white : c.withOpacity(0.1)),
          border: mine ? null : Border.all(color: c.withOpacity(0.3), width: 2),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (replyText != null)
            Container(
              margin: const EdgeInsets.only(bottom: 6),
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: (mine ? Colors.black : Colors.grey).withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(replyName ?? '',
                    style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.bold,
                        color: mine ? Colors.white : Colors.black87)),
                Text(replyText, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11, color: mine ? Colors.white70 : Colors.black54)),
              ]),
            ),
          if (!mine && name != null)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Text(name, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: c)),
              if (senderRole != 'student')
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(roleLabel(senderRole),
                      style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: c)),
                ),
            ]),
          Text(text, style: TextStyle(color: mine ? Colors.white : Colors.black87)),
          const SizedBox(height: 2),
          Text(DateFormat('HH:mm').format(time),
              style: TextStyle(fontSize: 10, color: mine ? Colors.white60 : Colors.grey)),
        ]),
      ),
    ),
  );
}

Widget replyBar(String who, String text, VoidCallback onClose) => Container(
      color: Colors.grey.shade100,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$who-д хариулж байна',
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: kTeal)),
            Text(text, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ]),
        ),
        IconButton(icon: const Icon(Icons.close, size: 18), onPressed: onClose),
      ]),
    );

Widget chatInput(TextEditingController c, bool sending, String hint, VoidCallback onSend) =>
    SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: c,
              onSubmitted: (_) => onSend(),
              decoration: InputDecoration(
                hintText: hint,
                isDense: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            style: IconButton.styleFrom(backgroundColor: kTeal),
            onPressed: sending ? null : onSend,
            icon: const Icon(Icons.send, size: 20),
          ),
        ]),
      ),
    );