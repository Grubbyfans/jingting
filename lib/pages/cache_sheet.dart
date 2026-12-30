import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/storage/cache_store.dart';
import '../core/theme/app_theme.dart';
import '../models/book.dart';
import '../models/chapter.dart';
import '../player/book_player.dart';

/// 缓存选集：支持「全选未缓存」「后 10 集」快捷勾选，后台队列下载
class CacheSheet extends StatefulWidget {
  final Book? book;
  final int? preselectIndex;
  const CacheSheet({super.key, this.book, this.preselectIndex});

  static Future<void> show(BuildContext context,
      {Book? book, int? preselectIndex}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      scrollControlDisabledMaxHeightRatio: 0.9,
      showDragHandle: true,
      builder: (_) => CacheSheet(
        book: book,
        preselectIndex: preselectIndex,
      ),
    );
  }

  @override
  State<CacheSheet> createState() => _CacheSheetState();
}

class _CacheSheetState extends State<CacheSheet> {
  final Set<int> _selected = {};
  bool _running = false;
  bool _initDone = false;

  Book? get _book => widget.book ?? context.read<BookPlayer>().book;

  List<Chapter> get _chapters {
    final explicit = widget.book?.chapters;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    return context.read<BookPlayer>().chapters;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() => _initDone = true);
    });
  }

  void _selectUncachedAll(CacheStore cache, String bvid, List<Chapter> chapters) {
    HapticFeedback.selectionClick();
    final uncached = <int>[];
    for (int i = 0; i < chapters.length; i++) {
      if (!cache.isCached(bvid, chapters[i].cid)) uncached.add(i);
    }
    setState(() {
      if (uncached.isNotEmpty && uncached.every(_selected.contains)) {
        _selected.clear();
      } else {
        _selected
          ..clear()
          ..addAll(uncached);
      }
    });
  }

  /// 从当前播放章节（或第一个未缓存章节）往后选 10 集未缓存内容
  void _selectNext10(
      CacheStore cache, BookPlayer player, String bvid, List<Chapter> chapters) {
    HapticFeedback.selectionClick();
    final start = widget.preselectIndex ??
        ((player.book?.bvid == bvid && player.index >= 0) ? player.index : 0);
    final picked = <int>[];
    for (int i = start; i < chapters.length && picked.length < 10; i++) {
      if (!cache.isCached(bvid, chapters[i].cid)) picked.add(i);
    }
    setState(() {
      _selected
        ..clear()
        ..addAll(picked);
    });
    if (picked.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('当前章节之后已全部缓存'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _start() async {
    if (_running || _selected.isEmpty) return;
    final book = _book;
    final chapters = _chapters;
    if (book == null || chapters.isEmpty) return;

    final player = context.read<BookPlayer>();
    final cache = context.read<CacheStore>();
    final list = _selected.toList()..sort();

    final items = <({
      int cid,
      String chapterTitle,
      int durationSec,
      int page,
      String part,
      int order
    })>[];
    for (final i in list) {
      if (i < 0 || i >= chapters.length) continue;
      final c = chapters[i];
      if (cache.isCached(book.bvid, c.cid)) continue;
      items.add((
        cid: c.cid,
        chapterTitle: '${c.page} · ${c.part}',
        durationSec: c.duration,
        page: c.page,
        part: c.part,
        order: i + 1,
      ));
    }

    final total = list.length;
    final already = total - items.length;
    if (items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('选中的 $total 集都已缓存'),
          duration: const Duration(seconds: 2),
        ),
      );
      Navigator.of(context).pop();
      return;
    }

    await cache.enqueue(
      bvid: book.bvid,
      bookTitle: book.cleanTitle,
      cover: book.pic,
      items: items,
      resolveUrl: (bvid, cid) => player.resolveUrlFor(bvid, cid),
      headers: player.downloadHeaders,
    );

    if (!mounted) return;
    HapticFeedback.lightImpact();
    setState(() => _running = false);
    final msg = already > 0
        ? '已开始后台缓存 ${items.length} 集（跳过 $already 集已缓存）'
        : '已开始后台缓存 ${items.length} 集';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cache = context.watch<CacheStore>();
    final player = context.read<BookPlayer>();
    final book = _book;
    final chapters = _chapters;

    if (!_initDone || chapters.isEmpty || book == null) {
      return SizedBox(
        height: 220,
        child: Center(
          child: CircularProgressIndicator(color: AppTheme.toneBrand),
        ),
      );
    }

    final bvid = book.bvid;
    final running = _running;
    final uncachedCount =
        chapters.where((c) => !cache.isCached(bvid, c.cid)).length;

    return SizedBox(
      height: MediaQuery.of(context).size.height * 0.74,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 6),
            child: Row(
              children: [
                Icon(Icons.download_for_offline_outlined,
                    size: 20, color: AppTheme.toneBrand),
                const SizedBox(width: 8),
                Text(
                  '缓存选集',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textMain,
                  ),
                ),
                const Spacer(),
                Text(
                  '未缓存 $uncachedCount / ${chapters.length}',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                '${book.cleanTitle} · 已占空间 ${cache.totalSizeText}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: AppTheme.textHint),
              ),
            ),
          ),
          // 快捷选择胶囊：未缓存全选 / 后 10 集 / 清空
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: Row(
              children: [
                _quickPill(
                  label: '后 10 集',
                  onTap: running
                      ? null
                      : () => _selectNext10(cache, player, bvid, chapters),
                ),
                const SizedBox(width: 8),
                _quickPill(
                  label: '全部未缓存',
                  onTap: running
                      ? null
                      : () => _selectUncachedAll(cache, bvid, chapters),
                ),
                if (_selected.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  _quickPill(
                    label: '清空',
                    onTap: running
                        ? null
                        : () {
                            HapticFeedback.selectionClick();
                            setState(() => _selected.clear());
                          },
                  ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: AppTheme.divider),
          Expanded(
            child: ListView.builder(
              itemCount: chapters.length,
              itemBuilder: (context, i) {
                final c = chapters[i];
                final cached = cache.isCached(bvid, c.cid);
                final task = cache.taskOf(bvid, c.cid);
                final busy = task != null && !task.done && !task.failed;
                return CheckboxListTile(
                  value: _selected.contains(i),
                  activeColor: AppTheme.accent,
                  onChanged: (running || cached)
                      ? null
                      : (v) => setState(() {
                            if (v == true) {
                              _selected.add(i);
                            } else {
                              _selected.remove(i);
                            }
                          }),
                  dense: true,
                  title: Text(
                    '${c.page} · ${c.part}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: cached ? AppTheme.textHint : AppTheme.textMain,
                    ),
                  ),
                  subtitle: Text(
                    busy
                        ? '下载中 ${(task.progress * 100).round()}%'
                        : cached
                            ? '已缓存'
                            : c.durationText,
                    style: TextStyle(
                      fontSize: 12,
                      color: busy || cached
                          ? AppTheme.toneBrand
                          : AppTheme.textSub,
                    ),
                  ),
                  secondary: cached && !busy
                      ? Icon(Icons.offline_pin_rounded,
                          size: 20, color: AppTheme.toneBrand)
                      : null,
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed:
                          (_running || _selected.isEmpty) ? null : _start,
                      icon: const Icon(Icons.download_rounded, size: 18),
                      label: Text(
                        running
                            ? '正在后台缓存…'
                            : '缓存选中的 ${_selected.length} 集（后台）',
                      ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '开始后可离开本页，完成后可在「我的 → 离线缓存」查看',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: AppTheme.textHint),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickPill({required String label, VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppTheme.surfaceHigh,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w500,
            color: onTap == null ? AppTheme.textHint : AppTheme.textMain,
          ),
        ),
      ),
    );
  }
}
