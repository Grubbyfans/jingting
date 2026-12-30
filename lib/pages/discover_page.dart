import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/nav/home_tabs.dart';
import '../core/storage/cache_store.dart';
import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/tv_mode.dart';
import '../data/seed_books.dart';
import '../models/book.dart';
import '../player/book_player.dart';
import '../services/bili_api.dart';
import '../widgets/book_cards.dart';
import '../widgets/book_cover.dart';
import '../widgets/focus_ring.dart';
import 'book_detail_page.dart';
import 'cache_page.dart';
import 'player_page.dart';
import 'search_page.dart';

/// 发现：参考静读风格 — 大标题 + 柔和胶囊搜索栏 + 渐隐分类条 + 无闪烁切换
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final _bili = BiliApi.instance;

  bool _searchFocused = false;

  int _cat = 0;
  bool _browseLoading = true;
  String? _browseError;
  List<Book> _browseBooks = [];
  final Map<int, List<Book>> _browseCache = {};

  @override
  void initState() {
    super.initState();
    HomeTabs.reselectTick.addListener(_onReselect);
    _loadBrowse();
  }

  @override
  void dispose() {
    HomeTabs.reselectTick.removeListener(_onReselect);
    _scrollController.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onReselect() {
    if (HomeTabs.index.value != 2 || !_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _switchCategory(int i) {
    if (i == _cat) return;
    setState(() => _cat = i);
    _loadBrowse();
  }

  Future<void> _loadBrowse({bool force = false}) async {
    final catIndex = _cat;
    if (!force && _browseCache.containsKey(catIndex)) {
      setState(() {
        _browseBooks = _browseCache[catIndex]!;
        _browseLoading = false;
        _browseError = null;
      });
      return;
    }
    final cat = DiscoverSeeds.categories[catIndex];
    setState(() {
      _browseLoading = true;
      _browseError = null;
    });
    try {
      await Future<void>.delayed(const Duration(milliseconds: 500));
      final list = catIndex == 0
          ? await _bili.rankHotNovel()
          : await _bili.search(cat.keyword);
      if (!mounted) return;
      _browseCache[catIndex] = list;
      if (_cat != catIndex) return;
      setState(() {
        _browseBooks = list;
        _browseLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      if (_cat != catIndex) return;
      setState(() {
        _browseLoading = false;
        _browseError = '$e';
      });
    }
  }

  void _openSearch([String? keyword]) {
    FocusScope.of(context).unfocus();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SearchPage(
          initialKeyword: keyword,
          autofocus: keyword == null || keyword.isEmpty,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final wide = TvMode.useWideLayout(context);
    if (wide) {
      final cat = DiscoverSeeds.categories[_cat];
      return Scaffold(
        body: RefreshIndicator(
          onRefresh: () => _loadBrowse(force: true),
          color: AppTheme.toneBrand,
          child: ListView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
            children: [
              _buildCategoryBar(),
              const SizedBox(height: 6),
              ..._buildBrowseChildren(cat),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: 18,
        title: Text(
          '发现',
          style: TextStyle(
            fontSize: 27,
            fontWeight: FontWeight.w800,
            color: AppTheme.textMain,
            letterSpacing: -0.5,
          ),
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: SizedBox(
              height: 46,
              child: InkWell(
                onTap: _openSearch,
                onFocusChange: (v) {
                  if (mounted && v != _searchFocused) {
                    setState(() => _searchFocused = v);
                  }
                },
                borderRadius: BorderRadius.circular(24),
                child: FocusRing(
                  focused: _searchFocused,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceHigh,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 20,
                          color: AppTheme.textSub,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          '搜索书名 / 作者 / 主播',
                          style: TextStyle(
                            fontSize: 14.5,
                            color: AppTheme.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(child: _buildBrowseBody()),
        ],
      ),
    );
  }

  Widget _buildBrowseBody() {
    final cat = DiscoverSeeds.categories[_cat];
    return Column(
      children: [
        _buildCategoryBar(),
        // 已有内容时切换分类，仅在顶部显示细进度条，不清空列表造成闪烁
        AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: (_browseLoading && _browseBooks.isNotEmpty) ? 2 : 0,
          child: (_browseLoading && _browseBooks.isNotEmpty)
              ? LinearProgressIndicator(
                  minHeight: 2,
                  color: AppTheme.toneBrand,
                  backgroundColor: Colors.transparent,
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _loadBrowse(force: true),
            color: AppTheme.toneBrand,
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: _buildBrowseChildren(cat),
            ),
          ),
        ),
      ],
    );
  }

  /// 分类横滑栏：右侧添加柔和渐隐遮罩，提示还有更多分类可滑
  Widget _buildCategoryBar() {
    return SizedBox(
      height: 46,
      child: ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          stops: [0.0, 0.90, 1.0],
          colors: [Colors.white, Colors.white, Colors.transparent],
        ).createShader(bounds),
        blendMode: BlendMode.dstIn,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 6, 28, 6),
          itemCount: DiscoverSeeds.categories.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final c = DiscoverSeeds.categories[i];
            return _CategoryChip(
              category: c,
              selected: i == _cat,
              onTap: () => _switchCategory(i),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildBrowseChildren(DiscoverCategory cat) {
    // 仅在首次无数据时居中显示加载态
    if (_browseLoading && _browseBooks.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 72),
          child: Center(
            child: CircularProgressIndicator(color: AppTheme.toneBrand),
          ),
        ),
      ];
    }
    return [
      if (_browseError != null) ...[
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Column(
            children: [
              Icon(Icons.cloud_off_outlined,
                  size: 38, color: AppTheme.textHint),
              const SizedBox(height: 10),
              Text(
                '检测到当前无网络，已自动切换离线播放',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppTheme.textSub),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () => _loadBrowse(force: true),
                child: const Text('重试'),
              ),
            ],
          ),
        ),
        ..._buildOfflineSection(),
      ] else if (_browseBooks.isNotEmpty)
        ..._buildRealResults(cat),
      ..._buildAnchorsSection(cat),
    ];
  }

  List<Widget> _buildOfflineSection() {
    final cached = context.watch<CacheStore>().cachedBooks();
    if (cached.isEmpty) return const [];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 10),
        child: Row(
          children: [
            Icon(Icons.download_done_rounded,
                size: 17, color: AppTheme.toneBrand),
            const SizedBox(width: 6),
            Text(
              '已缓存的书籍',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMain,
              ),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CachePage()),
              ),
              child: Text(
                '全部 ${cached.length} 本',
                style: TextStyle(fontSize: 13, color: AppTheme.toneBrand),
              ),
            ),
          ],
        ),
      ),
      ...cached.take(12).map((b) {
        final book = Book(bvid: b.bvid, aid: 0, title: b.title, pic: b.cover);
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _OfflineBookTile(book: book, count: b.count),
        );
      }),
    ];
  }

  List<Widget> _buildRealResults(DiscoverCategory cat) {
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 2, 2, 12),
        child: Row(
          children: [
            Text(
              _cat == 0 ? '热门榜单' : cat.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMain,
              ),
            ),
            const SizedBox(width: 6),
            IconButton(
              onPressed: () => _loadBrowse(force: true),
              icon: Icon(Icons.refresh_rounded,
                  size: 18, color: AppTheme.textSub),
              tooltip: '刷新',
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            ),
            const Spacer(),
            TextButton(
              onPressed: () => _openMore(cat),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '更多',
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
          ],
        ),
      ),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: bookGridColumns(context),
          mainAxisSpacing: 16,
          crossAxisSpacing: 13,
          childAspectRatio: 0.55,
        ),
        itemCount: _browseBooks.length,
        itemBuilder: (context, i) {
          final b = _browseBooks[i];
          return BookGridItem(book: b, onTap: () => _open(b));
        },
      ),
      const SizedBox(height: 16),
    ];
  }

  void _openMore(DiscoverCategory cat) {
    final kw = _cat == 0 ? '有声小说' : cat.keyword;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SearchPage(initialKeyword: kw, autofocus: false),
      ),
    );
  }

  List<Widget> _buildAnchorsSection(DiscoverCategory cat) {
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 8, 2, 12),
        child: Row(
          children: [
            Text(
              '精选主播',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.textMain,
              ),
            ),
            const Spacer(),
            Text(
              '点击查看 TA 的作品',
              style: TextStyle(fontSize: 11.5, color: AppTheme.textHint),
            ),
          ],
        ),
      ),
      SizedBox(
        height: 116,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 2),
          itemCount: cat.anchors.length,
          separatorBuilder: (_, _) => const SizedBox(width: 14),
          itemBuilder: (context, i) {
            final a = cat.anchors[i];
            return _AnchorTile(
              anchor: a,
              onTap: () => _openSearch(a.keyword),
            );
          },
        ),
      ),
      const SizedBox(height: 8),
    ];
  }

  void _open(Book book) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookDetailPage(bvid: book.bvid)),
    );
  }
}

class _CategoryChip extends StatefulWidget {
  final DiscoverCategory category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_CategoryChip> createState() => _CategoryChipState();
}

class _CategoryChipState extends State<_CategoryChip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = widget.category;
    final selected = widget.selected;
    return InkWell(
      onTap: widget.onTap,
      onFocusChange: (v) {
        if (mounted && v != _focused) setState(() => _focused = v);
      },
      borderRadius: BorderRadius.circular(20),
      child: FocusRing(
        focused: _focused,
        borderRadius: BorderRadius.circular(20),
        color: selected ? Colors.white : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: selected ? AppTheme.accent : AppTheme.surfaceHigh,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Icon(
                c.icon,
                size: 15,
                color: selected ? Colors.white : AppTheme.textSub,
              ),
              const SizedBox(width: 5.5),
              Text(
                c.label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? Colors.white : AppTheme.textSub,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnchorTile extends StatefulWidget {
  final AnchorPick anchor;
  final VoidCallback onTap;

  const _AnchorTile({required this.anchor, required this.onTap});

  @override
  State<_AnchorTile> createState() => _AnchorTileState();
}

class _AnchorTileState extends State<_AnchorTile> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final a = widget.anchor;
    return InkWell(
      onTap: widget.onTap,
      onFocusChange: (v) {
        if (mounted && v != _focused) setState(() => _focused = v);
      },
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 80,
        child: Column(
          children: [
            FocusRing(
              focused: _focused,
              borderRadius: BorderRadius.circular(30),
              child: Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      a.color.withValues(alpha: 0.85),
                      a.color.withValues(alpha: 0.60),
                    ],
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  a.name.characters.first,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              a.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _focused ? AppTheme.toneBrand : AppTheme.textMain,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              a.works,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 10.5, color: AppTheme.textHint),
            ),
          ],
        ),
      ),
    );
  }
}

class _OfflineBookTile extends StatelessWidget {
  final Book book;
  final int count;
  const _OfflineBookTile({required this.book, required this.count});

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    return Material(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () async {
          final cache = context.read<CacheStore>();
          final entries = cache.entriesOf(book.bvid)
            ..sort(CacheEntry.compareByOrder);
          if (entries.isEmpty) return;
          final shelf = ShelfStore.instance.byBvid(book.bvid);
          final cid = (shelf != null &&
                  entries.any((e) => e.cid == shelf.lastCid))
              ? shelf.lastCid
              : entries.first.cid;
          final r = await BookPlayer.instance
              .playCachedEntry(book.bvid, cid, book);
          if (!context.mounted) return;
          switch (r) {
            case CachePlayOutcome.okOffline:
            case CachePlayOutcome.okOnline:
              navigator.push(PlayerPage.route());
              return;
            case CachePlayOutcome.fileMissing:
              messenger.showSnackBar(
                const SnackBar(content: Text('缓存文件已丢失，请重新缓存')),
              );
              return;
            case CachePlayOutcome.failed:
              messenger.showSnackBar(
                const SnackBar(content: Text('当前无网络，且该集无法播放')),
              );
              return;
          }
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              BookCover(
                url: book.pic,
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
                      book.cleanTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textMain,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(Icons.offline_pin_rounded,
                            size: 13, color: AppTheme.toneBrand),
                        const SizedBox(width: 4),
                        Text(
                          '已缓存 $count 集 · 离线可听',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: AppTheme.textSub,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Icon(Icons.play_arrow_rounded,
                  size: 26, color: AppTheme.toneBrand),
            ],
          ),
        ),
      ),
    );
  }
}
