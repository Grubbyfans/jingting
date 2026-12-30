import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../player/book_player.dart';
import '../widgets/book_cover.dart';
import '../widgets/shelf_common.dart';
import '../widgets/tv_page_scaffold.dart';
import 'book_detail_page.dart';
import 'player_page.dart';

/// 最近收听：点击整行直接续播（与书架肌肉记忆一致），右侧提供书籍详情快捷入口
class RecentPage extends StatelessWidget {
  const RecentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<ShelfStore>();
    final items = shelf.books.where((b) => b.positionMs > 0).toList();

    return TvPageScaffold(
      title: const Text('最近收听'),
      body: items.isEmpty
          ? const EmptyShelfView(
              icon: Icons.headphones_outlined,
              title: '还没有收听记录',
              subtitle: '开始收听一本书后，这里会显示续听进度',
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
                          _RecentTile(sb: items[i]),
                          if (i != items.length - 1)
                            Divider(
                              height: 1,
                              indent: 84,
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

class _RecentTile extends StatelessWidget {
  final ShelfBook sb;
  const _RecentTile({required this.sb});

  @override
  Widget build(BuildContext context) {
    final player = context.watch<BookPlayer>();
    final isCurrent = player.book?.bvid == sb.book.bvid;
    final chapter = sb.lastChapterIndex + 1;

    return InkWell(
      onTap: () => _resume(context, player),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Stack(
              children: [
                BookCover(
                  url: sb.book.pic,
                  width: 56,
                  height: 56,
                  borderRadius: BorderRadius.circular(9),
                ),
                if (isCurrent && player.isPlaying)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(9),
                      ),
                      child: const Icon(
                        Icons.equalizer_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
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
                  const SizedBox(height: 4),
                  Text(
                    '第 $chapter 章 · ${sb.progressText}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: sb.percent,
                      minHeight: 3.5,
                      backgroundColor: AppTheme.surfaceHigh,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppTheme.toneBrand),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: '书籍详情',
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => BookDetailPage(bvid: sb.book.bvid),
                  ),
                );
              },
              icon: Icon(
                Icons.chevron_right_rounded,
                size: 22,
                color: AppTheme.textHint,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _resume(BuildContext context, BookPlayer player) async {
    HapticFeedback.selectionClick();
    if (player.book?.bvid == sb.book.bvid && player.loaded) {
      Navigator.of(context).push(PlayerPage.route());
      return;
    }
    player.flushProgress();
    final navigator = Navigator.of(context);
    navigator.push(PlayerPage.route());
    await player.resumeShelf(sb);
  }
}
