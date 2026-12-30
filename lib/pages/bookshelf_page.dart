import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/tv_mode.dart';
import '../player/book_player.dart';
import '../services/bili_api.dart';
import '../widgets/book_cards.dart';
import '../widgets/shelf_common.dart';
import '../widgets/shelf_resume_button.dart';

/// 书架：收藏的书籍 + 续读进度（参考静读大标题 + 留白网格风格）
class BookshelfPage extends StatefulWidget {
  const BookshelfPage({super.key});

  @override
  State<BookshelfPage> createState() => _BookshelfPageState();
}

class _BookshelfPageState extends State<BookshelfPage> {
  /// 已经拉过章节数的书，避免每帧重复请求
  static final _asked = <String>{};

  /// 后台补全总章节数：整本书的百分比要除以真实章节数。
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
          _asked.remove(bvid); // 没网就算了，下次再试
        }
      }());
    }
  }

  @override
  Widget build(BuildContext context) {
    final shelf = context.watch<ShelfStore>();
    final player = context.watch<BookPlayer>();
    final books = shelf.books;
    _backfillTotals(books);

    ShelfBook? last;
    final live = player.book;
    if (live != null) {
      last = shelf.byBvid(live.bvid);
    } else {
      for (final b in books) {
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
                  if (books.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        '共 ${books.length} 本',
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
      body: books.isEmpty
          ? const EmptyShelfView()
          : GridView.builder(
              padding: EdgeInsets.fromLTRB(16, wide ? 14 : 6, 16, 84),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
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
                  onLongPress: () => confirmRemoveFromShelf(context, sb),
                );
              },
            ),
    );
  }
}
