import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/nav/home_tabs.dart';
import '../core/storage/bookmark_store.dart';
import '../core/storage/cache_store.dart';
import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/tv_mode.dart';
import '../player/book_player.dart';
import '../utils/format.dart';
import '../widgets/book_cover.dart';
import '../widgets/shelf_common.dart';
import 'bookmarks_page.dart';
import 'cache_page.dart';
import 'player_page.dart';
import 'recent_page.dart';
import 'sleep_timer_page.dart';

/// 收听首页：参考静读风格 — 继续收听主卡 + 三格概览 + 最近收听 + 最近书签
class ListeningPage extends StatefulWidget {
  const ListeningPage({super.key});

  @override
  State<ListeningPage> createState() => _ListeningPageState();
}

class _ListeningPageState extends State<ListeningPage> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    HomeTabs.reselectTick.addListener(_onReselect);
  }

  @override
  void dispose() {
    HomeTabs.reselectTick.removeListener(_onReselect);
    _scrollController.dispose();
    super.dispose();
  }

  void _onReselect() {
    if (HomeTabs.index.value != 0 || !_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _push(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<ShelfStore>();
    final player = context.watch<BookPlayer>();
    final bookmarks = context.watch<BookmarkStore>().all;
    final cacheCount = context.watch<CacheStore>().entries.length;

    final listening = shelf.books.where((b) => b.hasProgress).toList();
    final liveBook = player.book;

    // 确定 Hero 主卡目标：优先当前播放器会话，否则取最近有进度的一本
    ShelfBook? heroShelf;
    if (liveBook != null) {
      heroShelf = shelf.byBvid(liveBook.bvid);
    } else if (listening.isNotEmpty) {
      heroShelf = listening.first;
    }

    final heroBvid = liveBook?.bvid ?? heroShelf?.book.bvid;
    final recentOthers = listening
        .where((b) => b.book.bvid != heroBvid)
        .take(4)
        .toList();

    final hasSleep =
        player.sleepRemaining > Duration.zero || player.stopAtChapterEnd;
    final wide = TvMode.useWideLayout(context);

    return Scaffold(
      appBar: wide
          ? null
          : AppBar(
              toolbarHeight: 68,
              titleSpacing: 18,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '收听',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                      letterSpacing: -0.5,
                      height: 1.15,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      hasSleep
                          ? (player.stopAtChapterEnd
                              ? '已开启播完本集自动暂停'
                              : '睡眠定时 · 剩 ${Fmt.sleepText(player.sleepRemaining)}')
                          : '继续你的有声书',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w400,
                        color: hasSleep ? AppTheme.toneBrand : AppTheme.textSub,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: IconButton(
                    tooltip: '睡眠定时',
                    style: IconButton.styleFrom(
                      backgroundColor: hasSleep
                          ? AppTheme.accentTint
                          : AppTheme.surfaceHigh,
                      minimumSize: const Size(38, 38),
                      padding: EdgeInsets.zero,
                    ),
                    icon: Icon(
                      hasSleep
                          ? Icons.bedtime_rounded
                          : Icons.bedtime_outlined,
                      size: 20,
                      color: hasSleep ? AppTheme.toneBrand : AppTheme.textMain,
                    ),
                    onPressed: () => _push(context, const SleepTimerPage()),
                  ),
                ),
              ],
            ),
      body: (liveBook == null && listening.isEmpty && bookmarks.isEmpty)
          ? const EmptyShelfView(
              icon: Icons.headphones_outlined,
              title: '还没有收听记录',
              subtitle: '去「发现」找一本喜欢的故事，点开就能听',
            )
          : ListView(
              controller: _scrollController,
              padding: EdgeInsets.fromLTRB(16, wide ? 14 : 4, 16, 88),
              children: [
                if (liveBook != null || heroShelf != null) ...[
                  _buildHeroCard(context, player, heroShelf),
                  const SizedBox(height: 14),
                ],
                _buildStatsCard(
                  context,
                  listeningCount: listening.length,
                  bookmarkCount: bookmarks.length,
                  cacheCount: cacheCount,
                ),
                if (recentOthers.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _sectionHeader(
                    title: '最近收听',
                    actionLabel: '全部',
                    onAction: () => _push(context, const RecentPage()),
                  ),
                  const SizedBox(height: 8),
                  _buildRecentCard(context, player, recentOthers),
                ] else if (listening.isNotEmpty && liveBook == null) ...[
                  // 只有 1 本且在主卡时，仍给完整记录入口方便查看
                  const SizedBox(height: 20),
                  _sectionHeader(
                    title: '最近收听',
                    actionLabel: '全部',
                    onAction: () => _push(context, const RecentPage()),
                  ),
                  const SizedBox(height: 8),
                  _buildRecentCard(context, player, listening.take(1).toList()),
                ],
                if (bookmarks.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _sectionHeader(
                    title: '最近书签',
                    actionLabel: '全部',
                    onAction: () => _push(context, const BookmarksPage()),
                  ),
                  const SizedBox(height: 8),
                  _buildBookmarksCard(
                    context,
                    player,
                    bookmarks.take(2).toList(),
                  ),
                ],
              ],
            ),
    );
  }

  /// 继续收听主卡
  Widget _buildHeroCard(
    BuildContext context,
    BookPlayer player,
    ShelfBook? sb,
  ) {
    final live = player.book;
    final book = live ?? sb!.book;
    final isLive = live != null && player.loaded;
    final isPlaying = isLive && player.isPlaying;
    final chapterText = isLive && player.currentChapter != null
        ? '第 ${player.currentChapter!.page} 章 · ${player.currentChapter!.part}'
        : (sb != null
            ? '第 ${sb.lastChapterIndex + 1} 章 · ${sb.progressText}'
            : '点击继续收听');
    final percent = sb?.percent ?? 0.0;
    final pctLabel = '${(percent * 100).round()}%';

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _openHero(context, player, sb, isLive),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isPlaying ? '正在收听' : '继续收听',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.toneBrand,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: AppTheme.softShadow,
                      ),
                      child: BookCover(
                        url: book.pic,
                        width: 82,
                        height: 110,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.cleanTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.textMain,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            chapterText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSub,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (sb != null && sb.hasProgress)
                            Row(
                              children: [
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(3),
                                    child: LinearProgressIndicator(
                                      value: percent.clamp(0.0, 1.0),
                                      minHeight: 4,
                                      backgroundColor: AppTheme.surfaceHigh,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        AppTheme.toneBrand,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  pctLabel,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppTheme.textSub,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 12),
                          FilledButton.icon(
                            onPressed: () =>
                                _openHero(context, player, sb, isLive),
                            style: FilledButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 8,
                              ),
                              minimumSize: const Size(0, 36),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: Icon(
                              isPlaying
                                  ? Icons.equalizer_rounded
                                  : Icons.play_arrow_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isPlaying ? '回到播放页' : '继续收听',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openHero(
    BuildContext context,
    BookPlayer player,
    ShelfBook? sb,
    bool isLive,
  ) async {
    HapticFeedback.selectionClick();
    if (isLive) {
      Navigator.of(context).push(PlayerPage.route());
      return;
    }
    if (sb != null) {
      await playFromShelf(context, sb);
    }
  }

  /// 三格概览卡：在听 / 书签 / 已缓存
  Widget _buildStatsCard(
    BuildContext context, {
    required int listeningCount,
    required int bookmarkCount,
    required int cacheCount,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Row(
            children: [
              _statCell(
                label: '在听',
                value: '$listeningCount',
                unit: '本',
                onTap: () => _push(context, const RecentPage()),
              ),
              _vDivider(),
              _statCell(
                label: '书签',
                value: '$bookmarkCount',
                unit: '个',
                onTap: () => _push(context, const BookmarksPage()),
              ),
              _vDivider(),
              _statCell(
                label: '已缓存',
                value: '$cacheCount',
                unit: '集',
                onTap: () => _push(context, const CachePage()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vDivider() {
    return Container(width: 0.7, height: 28, color: AppTheme.divider);
  }

  Widget _statCell({
    required String label,
    required String value,
    required String unit,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            children: [
              Text(
                label,
                style: TextStyle(fontSize: 11.5, color: AppTheme.textSub),
              ),
              const SizedBox(height: 4),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                    TextSpan(
                      text: ' $unit',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: AppTheme.textSub,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionHeader({
    required String title,
    required String actionLabel,
    required VoidCallback onAction,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.textMain,
            ),
          ),
          const Spacer(),
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    actionLabel,
                    style: TextStyle(
                      fontSize: 13,
                      color: AppTheme.textSub,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 17,
                    color: AppTheme.textHint,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentCard(
    BuildContext context,
    BookPlayer player,
    List<ShelfBook> items,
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
            for (int i = 0; i < items.length; i++) ...[
              _recentTile(context, player, items[i]),
              if (i != items.length - 1)
                Divider(
                  height: 1,
                  indent: 76,
                  endIndent: 16,
                  color: AppTheme.divider,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _recentTile(
    BuildContext context,
    BookPlayer player,
    ShelfBook sb,
  ) {
    final isCurrent = player.book?.bvid == sb.book.bvid;
    return InkWell(
      onTap: () => playFromShelf(context, sb),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
        child: Row(
          children: [
            BookCover(
              url: sb.book.pic,
              width: 48,
              height: 48,
              borderRadius: BorderRadius.circular(8),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sb.book.cleanTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: isCurrent ? AppTheme.toneBrand : AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '第 ${sb.lastChapterIndex + 1} 章 · ${sb.progressText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(
                      value: sb.percent.clamp(0.0, 1.0),
                      minHeight: 3,
                      backgroundColor: AppTheme.surfaceHigh,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppTheme.toneBrand),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isCurrent && player.isPlaying
                  ? Icons.equalizer_rounded
                  : Icons.play_arrow_rounded,
              size: 24,
              color: AppTheme.toneBrand,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarksCard(
    BuildContext context,
    BookPlayer player,
    List<Bookmark> items,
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
            for (int i = 0; i < items.length; i++) ...[
              InkWell(
                onTap: () => _openBookmark(context, player, items[i]),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.accentTint,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          Icons.bookmark_rounded,
                          size: 18,
                          color: AppTheme.toneBrand,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              items[i].bookTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textMain,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${items[i].chapterTitle} · ${items[i].positionText}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.textSub,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: AppTheme.textHint,
                      ),
                    ],
                  ),
                ),
              ),
              if (i != items.length - 1)
                Divider(
                  height: 1,
                  indent: 62,
                  endIndent: 16,
                  color: AppTheme.divider,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openBookmark(
    BuildContext context,
    BookPlayer player,
    Bookmark bm,
  ) async {
    HapticFeedback.selectionClick();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final route = PlayerPage.route();
    navigator.push(route);
    final ok = await player.playBookmark(bm);
    if (!context.mounted) return;
    if (!ok) {
      messenger.showSnackBar(
        const SnackBar(content: Text('书签加载失败，请检查网络后重试')),
      );
      if (route.isCurrent) navigator.pop();
    }
  }
}
