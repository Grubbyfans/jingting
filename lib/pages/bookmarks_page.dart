import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/storage/bookmark_store.dart';
import '../core/theme/app_theme.dart';
import '../player/book_player.dart';
import '../widgets/shelf_common.dart';
import '../widgets/tv_page_scaffold.dart';
import 'player_page.dart';

/// 播放书签：集中查看所有书签，点击直接进播放页加载（可随时返回，不卡死）
class BookmarksPage extends StatelessWidget {
  const BookmarksPage({super.key});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<BookmarkStore>().all;

    return TvPageScaffold(
      title: const Text('播放书签'),
      actions: [
        if (items.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${items.length} 个',
                style: TextStyle(color: AppTheme.textSub, fontSize: 13),
              ),
            ),
          ),
      ],
      body: items.isEmpty
          ? const EmptyShelfView(
              icon: Icons.bookmarks_outlined,
              title: '还没有播放书签',
              subtitle: '播放时点「书签」记下位置，之后在这里一点就能跳回去',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                Container(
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
                          _BookmarkTile(bm: items[i]),
                          if (i != items.length - 1)
                            Divider(
                              height: 1,
                              indent: 68,
                              endIndent: 16,
                              color: AppTheme.divider,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _BookmarkTile extends StatelessWidget {
  final Bookmark bm;
  const _BookmarkTile({required this.bm});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _open(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.accentTint,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.bookmark_rounded,
                size: 20,
                color: AppTheme.toneBrand,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    bm.bookTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textMain,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${bm.chapterTitle} · ${bm.positionText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, color: AppTheme.textSub),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    bm.createdText,
                    style: TextStyle(fontSize: 11, color: AppTheme.textHint),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: '删除书签',
              onPressed: () => _delete(context),
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 19,
                color: AppTheme.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 直接进入播放页并在后台加载书签，弱网下用户可随时返回取消
  Future<void> _open(BuildContext context) async {
    HapticFeedback.selectionClick();
    final player = context.read<BookPlayer>();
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

  Future<void> _delete(BuildContext context) async {
    final store = context.read<BookmarkStore>();
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(
          '删除书签',
          style: TextStyle(fontSize: 17, color: AppTheme.textMain),
        ),
        content: Text(
          '确定删除《${bm.bookTitle}》的这条书签吗？',
          style: TextStyle(fontSize: 13, color: AppTheme.textSub, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('取消', style: TextStyle(color: AppTheme.textSub)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              '删除',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await store.remove(bm.id);
    messenger.showSnackBar(const SnackBar(content: Text('书签已删除')));
  }
}
