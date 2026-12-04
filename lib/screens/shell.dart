import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../services/auth_service.dart';
import '../state/tab_nav.dart';
import '../state/viewer.dart';
import '../widgets/common.dart';
import '../widgets/nav.dart';
import 'admin/admin_screens.dart';
import 'assistant_screen.dart';
import 'events_screen.dart';
import 'explore_screen.dart';
import 'feed_screen.dart';
import 'groups_screen.dart';
import 'messages_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'saved_screen.dart';
import 'settings_screen.dart';
import 'study_screen.dart';

class Shell extends StatelessWidget {
  const Shell({super.key});

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    if (v.profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const _ShellBody();
  }
}

class _Tab {
  const _Tab(this.label, this.icon, this.activeIcon);
  final String label;
  final IconData icon, activeIcon;
}

const _tabs = [
  _Tab('Feed', Icons.home_outlined, Icons.home_rounded),
  _Tab('Groups', Icons.groups_outlined, Icons.groups_rounded),
  _Tab('Chat', Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded),
  _Tab('Study', Icons.menu_book_outlined, Icons.menu_book_rounded),
  _Tab('AI Assistant', Icons.auto_awesome_outlined, Icons.auto_awesome_rounded),
  _Tab('Profile', Icons.person_outline_rounded, Icons.person_rounded),
];

class _ShellBody extends StatelessWidget {
  const _ShellBody();

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<TabNav>();
    final v = context.watch<ViewerData>();
    final p = context.pal;

    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= 900
          ? _desktop(context, nav, v, p)
          : _mobile(context, nav, v, p),
    );
  }

  Widget _desktop(BuildContext context, TabNav nav, ViewerData v, Pal p) =>
      Scaffold(
        backgroundColor: p.bg,
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1230),
              child: Column(
                children: [
                  _DesktopTopBar(viewer: v),
                  if (!v.emailVerified) _EmailVerificationBanner(viewer: v),
                  Expanded(
                    child: Row(
                      children: [
                        _DesktopSidebar(
                          index: nav.index,
                          viewer: v,
                          onSelect: nav.go,
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
                            child: IndexedStack(
                              index: nav.index,
                              children: [
                                LayoutBuilder(
                                  builder: (context, constraints) {
                                    if (constraints.maxWidth < 900) {
                                      return const FeedScreen();
                                    }
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: ConstrainedBox(
                                            constraints: const BoxConstraints(
                                              maxWidth: 600,
                                            ),
                                            child: const FeedScreen(),
                                          ),
                                        ),
                                        const SizedBox(width: 20),
                                        const SizedBox(
                                          width: 320,
                                          child: AssistantScreen(compact: true),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                                const GroupsScreen(),
                                const MessagesScreen(),
                                const StudyScreen(),
                                const AssistantScreen(),
                                const ProfileScreen(embedded: true),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _mobile(BuildContext context, TabNav nav, ViewerData v, Pal p) =>
      Scaffold(
        drawer: const _AppDrawer(),
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 12, 6),
                child: Row(
                  children: [
                    Builder(
                      builder: (ctx) => IconButton(
                        icon: const Icon(Icons.menu_rounded),
                        tooltip: 'Menu',
                        onPressed: () => Scaffold.of(ctx).openDrawer(),
                      ),
                    ),
                    Text('campusconnect', style: Txt.brandLarge(context)),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Messages',
                      onPressed: () => nav.go(2),
                      icon: const Icon(Icons.chat_bubble_outline_rounded),
                    ),
                    IconButton(
                      tooltip: 'Notifications',
                      onPressed: () =>
                          pushPage(context, const NotificationsScreen()),
                      icon: Badge(
                        isLabelVisible: v.unreadCount > 0,
                        label: Text('${v.unreadCount}'),
                        child: const Icon(Icons.notifications_none_rounded),
                      ),
                    ),
                    const SizedBox(width: 2),
                    GestureDetector(
                      onTap: () => pushPage(context, const ProfileScreen()),
                      child: Avatar(v.me.initials, radius: 16),
                    ),
                  ],
                ),
              ),
              if (!v.emailVerified)
                Container(
                  margin: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                  decoration: BoxDecoration(
                    color: p.tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Verify your email to keep your account secure.',
                          style: TextStyle(fontSize: 12, color: p.ink),
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          try {
                            await AuthService.resendVerification();
                            if (context.mounted)
                              toast(context, 'Verification email sent.');
                          } catch (e) {
                            if (context.mounted) toastError(context, e);
                          }
                        },
                        child: const Text(
                          'Resend',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                      TextButton(
                        onPressed: () => v.reloadUser(),
                        child: const Text(
                          'I\u2019ve verified',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: IndexedStack(
                      index: nav.index,
                      children: const [
                        FeedScreen(),
                        GroupsScreen(),
                        MessagesScreen(),
                        StudyScreen(),
                        AssistantScreen(),
                        ProfileScreen(embedded: true),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: _BottomNav(index: nav.index, onTap: nav.go),
      );
}

class _DesktopTopBar extends StatefulWidget {
  const _DesktopTopBar({required this.viewer});
  final ViewerData viewer;

  @override
  State<_DesktopTopBar> createState() => _DesktopTopBarState();
}

class _DesktopTopBarState extends State<_DesktopTopBar> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final nav = context.read<TabNav>();
    return Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(bottom: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 190,
            child: Row(
              children: [
                ShaderMask(
                  shaderCallback: (bounds) =>
                      campusGradient.createShader(bounds),
                  child: const Icon(
                    Icons.school_rounded,
                    color: Colors.white,
                    size: 23,
                  ),
                ),
                const SizedBox(width: 8),
                ShaderMask(
                  shaderCallback: (bounds) =>
                      campusGradient.createShader(bounds),
                  child: const Text(
                    'CampusConnect',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _search,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (query) {
                      if (query.trim().isEmpty) return;
                      nav.searchCampus(query);
                      _search.clear();
                    },
                    decoration: InputDecoration(
                      hintText: 'Search posts, groups, study sessions…',
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: p.muted,
                        size: 19,
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      filled: true,
                      fillColor: p.tint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: () => pushPage(context, const NotificationsScreen()),
            icon: Badge(
              isLabelVisible: widget.viewer.unreadCount > 0,
              label: Text('${widget.viewer.unreadCount}'),
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Messages',
            onPressed: () => nav.go(2),
            icon: const Icon(Icons.chat_bubble_outline_rounded),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: () => nav.go(5),
            borderRadius: BorderRadius.circular(24),
            child: Avatar(widget.viewer.me.initials, radius: 17),
          ),
        ],
      ),
    );
  }
}

class _DesktopSidebar extends StatelessWidget {
  const _DesktopSidebar({
    required this.index,
    required this.viewer,
    required this.onSelect,
  });

  final int index;
  final ViewerData viewer;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: 212,
      decoration: BoxDecoration(
        color: p.card,
        border: Border(right: BorderSide(color: p.line)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 18),
          for (var i = 0; i < _tabs.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
              child: Material(
                color: i == index ? p.tint : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => onSelect(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          i == index ? _tabs[i].activeIcon : _tabs[i].icon,
                          size: 19,
                          color: i == index ? p.primary : p.muted,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          _tabs[i].label,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: i == index
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color: i == index ? p.primary : p.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 14),
            child: Material(
              color: p.tint.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => onSelect(5),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Avatar(viewer.me.initials, radius: 17),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              viewer.me.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.ink,
                              ),
                            ),
                            Text(
                              'Student',
                              style: Txt.caption(context)
                                  .copyWith(fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmailVerificationBanner extends StatelessWidget {
  const _EmailVerificationBanner({required this.viewer});
  final ViewerData viewer;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      width: double.infinity,
      color: p.tint,
      padding: const EdgeInsets.fromLTRB(24, 6, 12, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              'Verify your email to keep your account secure.',
              style: Txt.caption(context),
            ),
          ),
          TextButton(
            onPressed: () async {
              try {
                await AuthService.resendVerification();
                if (context.mounted) toast(context, 'Verification email sent.');
              } catch (e) {
                if (context.mounted) toastError(context, e);
              }
            },
            child: const Text('Resend'),
          ),
          TextButton(
            onPressed: viewer.reloadUser,
            child: const Text('I\u2019ve verified'),
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.index, required this.onTap});
  final int index;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < _tabs.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        height: 2.5,
                        width: 24,
                        decoration: BoxDecoration(
                          color: i == index ? p.primary : Colors.transparent,
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(3),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Icon(
                        i == index ? _tabs[i].activeIcon : _tabs[i].icon,
                        size: 22,
                        color: i == index ? p.primary : p.muted,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        i == 4 ? 'AI' : _tabs[i].label,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: i == index ? p.primary : p.muted,
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AppDrawer extends StatelessWidget {
  const _AppDrawer();

  @override
  Widget build(BuildContext context) {
    final v = context.watch<ViewerData>();
    final me = v.me;

    Widget item(IconData icon, String label, Widget page, {int badge = 0}) =>
        ListTile(
          leading: Badge(
            isLabelVisible: badge > 0,
            label: Text('$badge'),
            child: Icon(icon),
          ),
          title: Text(label),
          onTap: () {
            Navigator.pop(context);
            pushPage(context, page);
          },
        );

    return Drawer(
      child: SafeArea(
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
              child: Row(
                children: [
                  Avatar(me.initials, radius: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          me.fullName,
                          style: Txt.h2(context),
                          overflow: TextOverflow.ellipsis,
                        ),
                        Text(
                          v.email,
                          style: Txt.caption(context),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            item(
              Icons.person_outline_rounded,
              'Profile',
              const ProfileScreen(),
            ),
            item(Icons.search_rounded, 'Explore people', const ExploreScreen()),
            item(Icons.event_outlined, 'Events', const EventsScreen()),
            item(
              Icons.bookmark_border_rounded,
              'Saved posts',
              const SavedScreen(),
            ),
            item(
              Icons.notifications_none_rounded,
              'Notifications',
              const NotificationsScreen(),
              badge: v.unreadCount,
            ),
            item(Icons.settings_outlined, 'Settings', const SettingsScreen()),
            if (me.isAdmin)
              item(
                Icons.shield_outlined,
                'Administration',
                const AdminScreen(),
              ),
            const Divider(height: 1),
            ListTile(
              leading: const Icon(Icons.logout_rounded),
              title: const Text('Sign out'),
              onTap: () async {
                Navigator.pop(context);
                await AuthService.signOut();
              },
            ),
          ],
        ),
      ),
    );
  }
}
