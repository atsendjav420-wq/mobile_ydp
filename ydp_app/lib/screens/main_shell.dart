import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../services/auth_service.dart';
import '../services/data_service.dart';
import '../theme.dart';
import 'home_screen.dart';
import 'topics_screen.dart';
import 'announcements_screen.dart';
import 'profile_screen.dart';
import '../nav.dart';
import 'announcements_screen.dart';
import 'chat_screen.dart';
import 'profile_screen.dart';
import '../services/extra_service.dart';

class ComingSoon extends StatelessWidget {
  final String title;
  const ComingSoon(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(child: Text('$title — удахгүй')),
      );
}

class _NavItem {
  final String label;
  final IconData icon;
  final List<String>? roles;
  const _NavItem(this.label, this.icon, [this.roles]);
}

const _drawerItems = [
  _NavItem('Материал', Icons.folder_outlined),
  _NavItem('Crush Box', Icons.favorite_border),
  _NavItem('Wish Box', Icons.star_border),
  _NavItem('Ирц', Icons.bar_chart, ['faci', 'admin']),
  _NavItem('Сурагч үүсгэх', Icons.person_add_alt, ['faci', 'admin']),
  _NavItem('Feedback', Icons.chat_bubble_outline),
  _NavItem('Шууд чат', Icons.mail_outline),
];

class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;
  int _unread = 0;

  @override
  void initState() {
    super.initState();
    _loadUnread();
  }

  String get _uid => context.read<AuthService>().profile!.id;

  Future<void> _loadUnread() async {
    final n = await DataService.unreadCount(_uid);
    if (mounted) setState(() => _unread = n);
  }

  Future<void> _openBell() async {
    final list = await DataService.notifications(_uid);
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (_, scroll) => Column(children: [
          ListTile(
            title: const Text('Мэдэгдэл',
                style: TextStyle(fontWeight: FontWeight.bold)),
            trailing: TextButton(
              onPressed: () async {
                await DataService.markAllRead(_uid);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Бүгдийг уншсан'),
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Text('Мэдэгдэл байхгүй'))
                : ListView.builder(
                    controller: scroll,
                    itemCount: list.length,
                    itemBuilder: (_, i) {
                      final n = list[i];
                      return ListTile(
                        tileColor: n.read ? null : kTeal.withOpacity(0.05),
                        leading: Icon(Icons.circle,
                            size: 10,
                            color: n.read ? Colors.transparent : kTeal),
                        title: Text(n.title,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: n.body == null
                            ? null
                            : Text(n.body!,
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                        trailing: Text(DateFormat('MM.dd').format(n.createdAt),
                            style: const TextStyle(fontSize: 11)),
                        onTap: () async {
                          if (!n.read) await DataService.markRead(n.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                          // TODO: n.link-ийг screen рүү хөрвүүлэх
                        },
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
    _loadUnread();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthService>();
    final p = auth.profile!;
    final accent = p.isFaci ? kOrange : kTeal;
    final roleLabel = p.isFaci ? 'Фаси' : p.isAdmin ? 'Админ' : 'Сурагч';

    final pages = [
      const HomeScreen(),
      const TopicsScreen(),
      const ComingSoon('Chat'),
      const AnnouncementsScreen(),
      const ProfileScreen(),
  ];

    return Scaffold(
      appBar: AppBar(
        title: Text(p.isFaci ? 'Фаси Dashboard' : 'YDP Dashboard',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            onPressed: _openBell,
            icon: Badge(
              isLabelVisible: _unread > 0,
              label: Text(_unread > 99 ? '99+' : '$_unread'),
              child: const Icon(Icons.notifications_none),
            ),
          ),
        ],
      ),
      drawer: Drawer(
        child: SafeArea(
          child: Column(children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: accent,
                child: Text(p.fullName.characters.first.toUpperCase(),
                    style: const TextStyle(color: Colors.white)),
              ),
              title: Text(p.fullName,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
              subtitle: Text('@${p.customId} · $roleLabel'),
            ),
            const Divider(),
            Expanded(
              child: ListView(
                children: _drawerItems
                    .where((i) => i.roles == null || i.roles!.contains(p.role))
                    .map((i) => ListTile(
                          leading: Icon(i.icon),
                          title: Text(i.label),
                          onTap: () {
                            Navigator.pop(context);
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => ComingSoon(i.label)));
                          },
                        ))
                    .toList(),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Гарах', style: TextStyle(color: Colors.red)),
              onTap: auth.signOut,
            ),
          ]),
        ),
      ),
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        indicatorColor: accent.withOpacity(0.15),
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Нүүр'),
          NavigationDestination(
              icon: Icon(Icons.menu_book_outlined), label: 'Топаки'),
          NavigationDestination(
              icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
          NavigationDestination(
              icon: Icon(Icons.campaign_outlined), label: 'Мэдээлэл'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Профайл'),
        ],
      ),
    );
  }
}