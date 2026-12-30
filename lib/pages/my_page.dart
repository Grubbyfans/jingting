import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_meta.dart';
import '../core/storage/bookmark_store.dart';
import '../core/storage/cache_store.dart';
import '../core/storage/follow_store.dart';
import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../core/theme/tv_mode.dart';
import '../player/book_player.dart';
import '../services/app_update.dart';
import '../services/auth_store.dart';
import '../services/browser.dart';
import '../widgets/book_cover.dart';
import '../widgets/focus_ring.dart';
import 'about_page.dart';
import 'bookmarks_page.dart';
import 'cache_page.dart';
import 'favorites_page.dart';
import 'follow_page.dart';
import 'player_page.dart';
import 'recent_page.dart';
import 'settings_page.dart';
import 'sleep_timer_page.dart';
import 'theme_page.dart';

/// 我的：参考静读分组纯白大圆角卡片风格，结构清晰克制
class MyPage extends StatelessWidget {
  const MyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<ShelfStore>();
    final player = context.watch<BookPlayer>();
    final auth = context.watch<LoginStore>();
    final follows = context.watch<FollowStore>().length;
    final cache = context.watch<CacheStore>();
    final cacheCount = cache.entries.length;
    final bookmarkCount = context.watch<BookmarkStore>().all.length;
    final cacheSize = cache.totalSizeText;
    final books = shelf.books;
    final reading = books.where((b) => b.positionMs > 0).toList();

    final wide = TvMode.useWideLayout(context);

    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              toolbarHeight: 62,
              titleSpacing: 18,
              title: Text(
                '我的',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.textMain,
                  letterSpacing: -0.5,
                ),
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: IconButton(
                    tooltip: '系统设置',
                    style: IconButton.styleFrom(
                      backgroundColor: AppTheme.surfaceHigh,
                      minimumSize: const Size(38, 38),
                      padding: EdgeInsets.zero,
                    ),
                    icon: Icon(
                      Icons.settings_outlined,
                      size: 20,
                      color: AppTheme.textMain,
                    ),
                    onPressed: () => _push(context, const SettingsPage()),
                  ),
                ),
              ],
            ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, wide ? 12 : 4, 16, 36),
        children: [
          _buildHeaderCard(context, shelf, auth, books, reading, cacheCount,
              follows),
          if (reading.isNotEmpty) ...[
            const SizedBox(height: 18),
            _buildContinueReading(context, reading),
          ],
          const SizedBox(height: 16),
          _groupCard(
            title: '听书',
            children: [
              _menuTile(
                context,
                icon: Icons.collections_bookmark_rounded,
                color: AppTheme.toneBrand,
                title: '我的书架',
                subtitle: books.isEmpty
                    ? '还没有收藏'
                    : '${books.length} 本 · 点击直接续播',
                onTap: () => _push(context, const FavoritesPage()),
              ),
              _menuTile(
                context,
                icon: Icons.headphones_rounded,
                color: AppTheme.toneCyan,
                title: '最近收听',
                subtitle: reading.isEmpty
                    ? '去发现找一本想听的书'
                    : '共 ${reading.length} 本在听',
                onTap: () => _push(context, const RecentPage()),
              ),
              _menuTile(
                context,
                icon: Icons.bookmarks_rounded,
                color: AppTheme.toneLilac,
                title: '播放书签',
                subtitle: bookmarkCount == 0
                    ? '听到关键处标记，随时跳回'
                    : '$bookmarkCount 个 · 快速跳回听到的位置',
                onTap: () => _push(context, const BookmarksPage()),
              ),
              _menuTile(
                context,
                icon: Icons.bedtime_rounded,
                color: AppTheme.toneViolet,
                title: '睡眠定时',
                subtitle: _sleepSubtitle(player),
                onTap: () => _push(context, const SleepTimerPage()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _groupCard(
            title: '离线与关注',
            children: [
              _menuTile(
                context,
                icon: Icons.download_for_offline_outlined,
                color: AppTheme.toneIce,
                title: '离线缓存',
                subtitle: cacheCount == 0
                    ? '详情页可缓存选集，无网也能听'
                    : '已缓存 $cacheCount 集 · $cacheSize',
                onTap: () => _push(context, const CachePage()),
              ),
              _menuTile(
                context,
                icon: Icons.person_search_rounded,
                color: AppTheme.toneCyan,
                title: '关注的 UP 主',
                subtitle: follows == 0
                    ? '搜索主播并关注，只听 TA 的内容'
                    : '已关注 $follows 位',
                onTap: () => _push(context, const FollowPage()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          _groupCard(
            title: '设置与关于',
            children: [
              _menuTile(
                context,
                icon: Icons.palette_outlined,
                color: AppTheme.toneLilac,
                title: '外观模式',
                subtitle: _themeSubtitle(),
                onTap: () => _push(context, const ThemePage()),
              ),
              _menuTile(
                context,
                icon: Icons.settings_outlined,
                color: AppTheme.toneIce,
                title: '系统设置',
                subtitle: '后台留存保护 · 播放',
                onTap: () => _push(context, const SettingsPage()),
              ),
              _menuTile(
                context,
                icon: Icons.system_update_alt_rounded,
                color: AppTheme.toneDeep,
                title: '检查更新',
                subtitle: _updateSubtitle(),
                onTap: () => _checkUpdate(context),
              ),
              _menuTile(
                context,
                icon: Icons.info_outline_rounded,
                color: AppTheme.toneInk,
                title: '关于我们',
                subtitle: '版本 ${AppMeta.version}',
                onTap: () => _push(context, const AboutPage()),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// 静读风格：纯白大圆角分组卡片 + 内部细线分隔
  Widget _groupCard({required String title, required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSub,
                  letterSpacing: 0.3,
                ),
              ),
            ),
            for (int i = 0; i < children.length; i++) ...[
              children[i],
              if (i != children.length - 1)
                Divider(
                  height: 1,
                  indent: 64,
                  endIndent: 16,
                  color: AppTheme.divider,
                ),
            ],
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  /// 顶部账号信息与四项统计合并在一个柔和卡片中
  Widget _buildHeaderCard(
    BuildContext context,
    ShelfStore shelf,
    LoginStore auth,
    List<ShelfBook> books,
    List<ShelfBook> reading,
    int cacheCount,
    int follows,
  ) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Column(
          children: [
            InkWell(
              onTap: () => _push(context, const SettingsPage()),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
                child: Row(
                  children: [
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.surfaceHigh,
                        image: auth.userFace.isNotEmpty
                            ? DecorationImage(
                                image: NetworkImage(auth.userFace),
                                fit: BoxFit.cover,
                                onError: (_, _) {},
                              )
                            : null,
                      ),
                      child: auth.userFace.isEmpty
                          ? Icon(
                              Icons.person_rounded,
                              size: 28,
                              color: AppTheme.toneBrand,
                            )
                          : null,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            auth.isLogin && auth.userName.isNotEmpty
                                ? auth.userName
                                : (auth.isLogin ? 'B 站用户' : '未登录'),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            auth.isLogin
                                ? '已登录 · ${shelf.books.length} 本在书架'
                                : '点此登录或进入系统设置',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSub,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppTheme.textHint,
                      size: 22,
                    ),
                  ],
                ),
              ),
            ),
            Divider(
              height: 1,
              indent: 16,
              endIndent: 16,
              color: AppTheme.divider,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
              child: Row(
                children: [
                  _statCell(
                    '${books.length}',
                    '书架',
                    onTap: () => _push(context, const FavoritesPage()),
                  ),
                  _statCell(
                    '${reading.length}',
                    '在听',
                    onTap: () => _push(context, const RecentPage()),
                  ),
                  _statCell(
                    '$cacheCount',
                    '已缓存',
                    onTap: () => _push(context, const CachePage()),
                  ),
                  _statCell(
                    '$follows',
                    '关注',
                    onTap: () => _push(context, const FollowPage()),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCell(String value, String label, {VoidCallback? onTap}) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Text(
                value,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textMain,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(fontSize: 11.5, color: AppTheme.textSub),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContinueReading(BuildContext context, List<ShelfBook> reading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text(
            '继续收听',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMain,
            ),
          ),
        ),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: reading.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) => _ContinueCard(sb: reading[i]),
          ),
        ),
      ],
    );
  }

  Widget _menuTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 19, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded,
                color: AppTheme.textHint, size: 20),
          ],
        ),
      ),
    );
  }

  String _sleepSubtitle(BookPlayer player) {
    final r = player.sleepRemaining;
    if (r == Duration.zero) return '未开启 · 到点自动暂停';
    return '还剩 ${r.inMinutes == 0 ? '${r.inSeconds}秒' : '${r.inMinutes} 分钟'}';
  }

  String _themeSubtitle() => switch (ThemeController.instance.mode) {
        ThemeMode.light => '浅色',
        ThemeMode.dark => '深色',
        ThemeMode.system => '跟随系统',
      };

  String _updateSubtitle() =>
      AppUpdate.enabled ? '当前 ${AppMeta.version}' : '更新检查暂未启用';

  Future<void> _checkUpdate(BuildContext context) async {
    if (!AppUpdate.configured) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('更新检查暂未启用'),
          duration: Duration(seconds: 1),
        ),
      );
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    final result = await AppUpdate.check();
    if (!context.mounted) return;
    if (result.error != null) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(result.error!),
          duration: const Duration(seconds: 2),
        ),
      );
      return;
    }
    if (!result.hasNewer) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('已是最新版本 ${AppMeta.version}'),
          duration: const Duration(seconds: 1),
        ),
      );
      return;
    }
    final apk = result.apkUrl ?? result.htmlUrl ?? '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(
          result.latestName?.isNotEmpty == true
              ? result.latestName!
              : '发现新版本 ${result.latestVersion}',
          style: TextStyle(color: AppTheme.textMain, fontSize: 17),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '当前版本 ${AppMeta.version} · 最新 ${result.latestVersion}',
                style: TextStyle(fontSize: 13, color: AppTheme.textSub),
              ),
              if ((result.changelog ?? '').isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  '更新内容：\n${result.changelog}',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSub,
                    height: 1.6,
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('稍后', style: TextStyle(color: AppTheme.textSub)),
          ),
          if (apk.isNotEmpty)
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _openUrl(context, apk);
              },
              child: Text(
                '下载更新',
                style: TextStyle(color: AppTheme.toneBrand),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await Browser.open(url);
    if (ok) return;
    await Clipboard.setData(ClipboardData(text: url));
    if (!context.mounted) return;
    messenger.showSnackBar(
      SnackBar(
        content: Text('下载链接已复制\n$url'),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

/// 「继续收听」横向卡片
class _ContinueCard extends StatefulWidget {
  final ShelfBook sb;
  const _ContinueCard({required this.sb});

  @override
  State<_ContinueCard> createState() => _ContinueCardState();
}

class _ContinueCardState extends State<_ContinueCard> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final sb = widget.sb;
    return InkWell(
      onTap: () async {
        final player = context.read<BookPlayer>();
        await player.resumeShelf(sb);
        if (!context.mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const PlayerPage()),
        );
      },
      onFocusChange: (v) {
        if (mounted && v != _focused) setState(() => _focused = v);
      },
      borderRadius: BorderRadius.circular(10),
      child: FocusRing(
        focused: _focused,
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          width: 112,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  BookCover(
                    url: sb.book.pic,
                    width: 112,
                    height: 76,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  Positioned(
                    top: 5,
                    left: 5,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 5.5, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.62),
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Text(
                        '${(sb.percent * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                sb.book.cleanTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textMain,
                ),
              ),
              Text(
                '第 ${sb.lastChapterIndex + 1} 章 · ${sb.positionText}',
                maxLines: 1,
                style: TextStyle(fontSize: 11, color: AppTheme.textSub),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
