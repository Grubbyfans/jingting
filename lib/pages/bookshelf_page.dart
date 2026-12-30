import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/nav/home_tabs.dart';
import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/tv_mode.dart';
import '../player/book_player.dart';
import '../services/bili_api.dart';
import '../widgets/book_cards.dart';
import '../widgets/shelf_common.dart';
import '../widgets/shelf_resume_button.dart';

/// 书架：收藏的书籍 + 续读进度（静读风格大标题 + 极简筛选条 + 留白网格）
class BookshelfPage extends StatefulWidget {
  const BookshelfPage({super.key});

  @override
  State<BookshelfPage> createState() => _BookshelfPageState();
}

class _BookshelfPageState extends State<BookshelfPage> {
  static final _asked = <String>{};
  final _scrollController = ScrollController();

  /// 0 = 全部，1 = 在听
  int _filter = 0;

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

  void _backfillTotals(List<ShelfBook> books) {
    for (final sb in books) {
      if (sb.totalChapters > 0) continue;
      final bvid = sb.book.bvid;
      if (bvid.isEmpty || !_asked.add(bvid)) continue;
      unawaited(() async {
        try {
          final chapters = await BiliApi.instance.pageList(bvid);
          if (chapters.isNotEmpty) {
            await ShelfStore.instance.setTotalChapters(bvid, chapters.length);
          }
        } catch (_) {
          _asked.remove(bvid);
        }
      }());
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<ShelfStore>();
    final player = context.watch<BookPlayer>();
    final allBooks = shelf.books;
    _backfillTotals(allBooks);

    final books = _filter == 1
        ? allBooks.where((b) => b.hasProgress).toList()
        : allBooks;

    ShelfBook? last;
    final live = player.book;
    if (live != null) {
      last = shelf.byBvid(live.bvid);
    } else {
      for (final b in allBooks) {
        if (b.hasProgress) {
          last = b;
          break;
        }
      }
    }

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
                    '书架',
                    style: TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textMain,
                      letterSpacing: -0.5,
                      height: 1.15,
                    ),
                  ),
                  if (allBooks.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '共 ${allBooks.length} 本',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w400,
                          color: AppTheme.textSub,
                        ),
                      ),
                    ),
                ],
              ),
              actions: [
                if (last != null || live != null)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Center(
                      child: ShelfResumeButton(last: last, size: 38),
                    ),
                  ),
              ],
            ),
      body: allBooks.isEmpty
          ? const EmptyShelfView()
          : Column(
              children: [
                _buildFilterBar(allBooks),
                Expanded(
                  child: books.isEmpty
                      ? Center(
                          child: Text(
                            '还没有在听的书，先点一本开始收听吧',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: AppTheme.textSub,
                            ),
                          ),
                        )
                      : GridView.builder(
                          controller: _scrollController,
                          padding:
                              EdgeInsets.fromLTRB(16, wide ? 10 : 6, 16, 84),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: bookGridColumns(context),
                            mainAxisSpacing: 18,
                            crossAxisSpacing: 14,
                            childAspectRatio: 0.54,
                          ),
                          itemCount: books.length,
                          itemBuilder: (context, i) {
                            final sb = books[i];
                            return BookGridItem(
                              book: sb.book,
                              badge: sb.hasProgress
                                  ? ShelfProgressBadge(percent: sb.percent)
                                  : null,
                              onTap: () => playFromShelf(context, sb),
                              onLongPress: () =>
                                  confirmRemoveFromShelf(context, sb),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }

  /// 静读极简文字筛选栏：全部 / 在听，底部 2px 墨色下划线
  Widget _buildFilterBar(List<ShelfBook> allBooks) {
    final listeningCount = allBooks.where((b) => b.hasProgress).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
      child: Row(
        children: [
          _filterTab(0, '全部'),
          const SizedBox(width: 22),
          _filterTab(1, listeningCount > 0 ? '在听 $listeningCount' : '在听'),
          const Spacer(),
          Text(
            '长按可移出书架',
            style: TextStyle(fontSize: 11, color: AppTheme.textHint),
          ),
        ],
      ),
    );
  }

  Widget _filterTab(int index, String label) {
    final active = _filter == index;
    return InkWell(
      onTap: () {
        if (_filter == index) return;
        setState(() => _filter = index);
      },
      borderRadius: BorderRadius.circular(6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                color: active ? AppTheme.textMain : AppTheme.textSub,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: active ? 24 : 0,
              height: 2,
              decoration: BoxDecoration(
                color: AppTheme.textMain,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
