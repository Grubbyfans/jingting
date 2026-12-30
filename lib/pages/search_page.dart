import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/storage/follow_store.dart';
import '../core/storage/search_history_store.dart';
import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/tv_mode.dart';
import '../data/seed_books.dart';
import '../models/book.dart';
import '../models/up_user.dart';
import '../services/bili_api.dart';
import '../utils/format.dart';
import '../widgets/book_cards.dart';
import '../widgets/focus_ring.dart';
import '../widgets/tv_letter_keyboard.dart';
import '../widgets/tv_page_scaffold.dart';
import 'book_detail_page.dart';
import 'up_home_page.dart';

/// 独立搜索页：对齐静读无边框胶囊搜索栏与低饱和黛蓝风格
class SearchPage extends StatefulWidget {
  final String? initialKeyword;
  final bool autofocus;
  const SearchPage({super.key, this.initialKeyword, this.autofocus = false});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _bili = BiliApi.instance;

  int _tab = 0;
  static const _tabs = ['听书', 'UP主'];

  List<Book> _results = [];
  List<UpUser> _ups = [];
  bool _loading = false;
  bool _loadingMore = false;
  bool _noMore = false;
  String? _error;
  bool _switching = false;

  int _page = 1;
  int _total = 0;
  static const int _pageSize = 20;
  bool _hasSearched = false;

  final _scrollController = ScrollController();
  bool _showTopButton = false;
  static const double _topButtonThreshold = 560;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_scrollListener);
    _controller.addListener(_onTextChanged);
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !TvMode.isTv(context)) _focusNode.requestFocus();
      });
    }
    if (widget.initialKeyword != null && widget.initialKeyword!.isNotEmpty) {
      _controller.text = widget.initialKeyword!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _search());
    }
  }

  void _onTextChanged() {
    if (mounted) setState(() {});
  }

  void _appendChar(String c) {
    final next = _controller.text + c;
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  void _backspace() {
    final text = _controller.text;
    if (text.isEmpty) return;
    var cut = text.length - 1;
    if (cut > 0) {
      final last = text.codeUnitAt(text.length - 1);
      final prev = text.codeUnitAt(text.length - 2);
      if (last >= 0xDC00 && last <= 0xDFFF && prev >= 0xD800 && prev <= 0xDBFF) {
        cut = text.length - 2;
      }
    }
    final next = text.substring(0, cut);
    _controller.value = TextEditingValue(
      text: next,
      selection: TextSelection.collapsed(offset: next.length),
    );
  }

  void _clearText() => _controller.clear();

  @override
  void dispose() {
    _scrollController.dispose();
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollListener() {
    if (_scrollController.hasClients) {
      final pos = _scrollController.position;
      final beyond = pos.pixels > _topButtonThreshold;
      if (beyond != _showTopButton) {
        setState(() => _showTopButton = beyond);
      }
      if (pos.pixels >= pos.maxScrollExtent - 200) _loadMore();
    }
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _search({bool recordHistory = true}) async {
    final kw = _controller.text.trim();
    if (kw.isEmpty) return;
    FocusScope.of(context).unfocus();
    if (recordHistory) {
      context.read<SearchHistoryStore>().add(kw);
    }
    setState(() {
      _loading = true;
      _error = null;
      _results = [];
      _ups = [];
      _page = 1;
      _total = 0;
      _noMore = false;
      _hasSearched = true;
    });
    if (_tab == 1) {
      try {
        final list = await _bili.searchUser(kw, pageSize: _pageSize);
        if (!mounted) return;
        setState(() {
          _ups = list;
          _loading = false;
          if (list.length < _pageSize) _noMore = true;
        });
      } catch (e) {
        if (!mounted) return;
        setState(() {
          _loading = false;
          _error = '搜索失败，请稍后重试';
        });
      }
      return;
    }
    try {
      var rawCount = _pageSize;
      final list = await _bili.search(
        kw,
        page: _page,
        pageSize: _pageSize,
        onFirstPage: (t) => _total = t,
        onRawCount: (c) => rawCount = c,
      );
      if (!mounted) return;
      setState(() {
        _results = list;
        _loading = false;
        if (rawCount < _pageSize) _noMore = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = '搜索失败，请稍后重试';
      });
    }
  }

  Future<void> _switchTab(int i) async {
    if (_tab == i || _switching) return;
    final kw = _controller.text.trim();
    if (kw.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => _switching = true);
    try {
      List<Book>? books;
      List<UpUser>? ups;
      var rawCount = _pageSize;
      if (i == 1) {
        ups = await _bili.searchUser(kw, pageSize: _pageSize);
      } else {
        books = await _bili.search(
          kw,
          pageSize: _pageSize,
          onRawCount: (c) => rawCount = c,
        );
      }
      if (!mounted) return;
      setState(() {
        _tab = i;
        _results = books ?? <Book>[];
        _ups = ups ?? <UpUser>[];
        _error = null;
        _page = 1;
        _total = 0;
        _noMore = (i == 1) ? (_ups.length < _pageSize) : (rawCount < _pageSize);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = '加载失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  Future<void> _loadMore() async {
    final kw = _controller.text.trim();
    if (kw.isEmpty || _loading || _loadingMore || _noMore) return;
    if (_tab == 1) return;
    if (_total > 0 && _page * _pageSize >= _total) {
      if (mounted) setState(() => _noMore = true);
      return;
    }
    final nextPage = _page + 1;
    setState(() => _loadingMore = true);
    try {
      var rawCount = _pageSize;
      final list = await _bili.search(
        kw,
        page: nextPage,
        pageSize: _pageSize,
        onRawCount: (c) => rawCount = c,
      );
      if (!mounted) return;
      setState(() {
        _page = nextPage;
        _results = [..._results, ...list];
        _loadingMore = false;
        if (rawCount < _pageSize) _noMore = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('加载更多失败，上滑重试'),
          duration: const Duration(seconds: 1),
          action: SnackBarAction(
            label: '重试',
            textColor: AppTheme.accentSoft,
            onPressed: _loadMore,
          ),
        ),
      );
    }
  }

  void _searchWith(String kw) {
    _controller.text = kw;
    _search();
  }

  Future<void> _confirmClearHistory(
      BuildContext context, SearchHistoryStore history) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('清空搜索历史',
            style: TextStyle(color: AppTheme.textMain, fontSize: 17)),
        content: Text('确定要清空全部搜索历史吗？此操作不可撤销。',
            style: TextStyle(color: AppTheme.textSub, fontSize: 13.5)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('取消', style: TextStyle(color: AppTheme.textSub)),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              '清空',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (ok == true) await history.clear();
  }

  @override
  Widget build(BuildContext context) {
    final wide = TvMode.useWideLayout(context);
    final mq = MediaQuery.sizeOf(context);
    final showKeyboard = wide &&
        (TvMode.isTv(context) || (mq.width >= 960 && mq.height >= 560));
    final fab = _showTopButton
        ? FloatingActionButton.small(
            tooltip: '返回顶部',
            heroTag: 'search-top',
            onPressed: _scrollToTop,
            backgroundColor: AppTheme.accent,
            foregroundColor: Colors.white,
            child: const Icon(Icons.arrow_upward_rounded),
          )
        : null;

    final content = Column(
      children: [
        _buildSearchBar(wide),
        if (_hasSearched) _buildTabs(),
        Expanded(child: _buildBody()),
      ],
    );

    if (wide) {
      return TvPageScaffold(
        title: const Text('搜索'),
        floatingActionButton: fab,
        body: Row(
          children: [
            Expanded(child: content),
            if (showKeyboard) ...[
              VerticalDivider(
                  width: 0.6, thickness: 0.6, color: AppTheme.divider),
              TvLetterKeyboard(
                onChar: _appendChar,
                onBackspace: _backspace,
                onClear: _clearText,
                onSearch: () => _search(),
              ),
            ],
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('搜索'),
        titleSpacing: 0,
      ),
      floatingActionButton: fab,
      body: content,
    );
  }

  /// 静读风格无边框柔和胶囊搜索栏
  Widget _buildSearchBar(bool wide) {
    return Padding(
      padding: EdgeInsets.fromLTRB(16, wide ? 2 : 4, 16, wide ? 8 : 10),
      child: SizedBox(
        height: 46,
        child: TextField(
          controller: _controller,
          focusNode: _focusNode,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _search(),
          style: TextStyle(fontSize: 14.5, color: AppTheme.textMain),
          decoration: InputDecoration(
            hintText: '搜索书名 / 作者 / 主播',
            hintStyle: TextStyle(fontSize: 14.5, color: AppTheme.textHint),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: AppTheme.textSub,
              size: 20,
            ),
            suffixIcon: _controller.text.isEmpty
                ? null
                : IconButton(
                    icon: Icon(
                      Icons.cancel_rounded,
                      color: AppTheme.textHint,
                      size: 18,
                    ),
                    onPressed: _clearText,
                  ),
            filled: true,
            fillColor: AppTheme.surfaceHigh,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(24),
              borderSide: BorderSide(color: AppTheme.toneBrand, width: 1.1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Container(
              height: 36,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: AppTheme.surfaceHigh,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  return Expanded(
                    child: _TabToggle(
                      label: _tabs[i],
                      active: _tab == i,
                      onTap: () => _switchTab(i),
                    ),
                  );
                }),
              ),
            ),
          ),
          if (_switching)
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.toneBrand,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return Center(
        child: CircularProgressIndicator(color: AppTheme.toneBrand),
      );
    }
    if (_error != null) {
      return _ErrorState(
        icon: Icons.cloud_off_outlined,
        message: _error!,
        onTap: _hasSearched ? _search : null,
      );
    }
    if (!_hasSearched) {
      return _buildSuggest();
    }
    if (_tab == 1) {
      if (_ups.isEmpty) {
        return _ErrorState(
          icon: Icons.person_search_outlined,
          message: '没有找到「${_controller.text}」相关的 UP 主',
        );
      }
      return _buildUpList();
    }
    if (_results.isEmpty) {
      return _ErrorState(
        icon: Icons.search_off_rounded,
        message: '没有找到「${_controller.text}」相关内容',
      );
    }
    final shelf = context.watch<ShelfStore>();
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 4, bottom: 16),
      itemCount: _results.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) return _buildResultsHeader();
        if (i == _results.length + 1) return _buildFooter();
        final b = _results[i - 1];
        return BookListTile(
          book: b,
          subtitle: [
            if (b.pages > 1) '${b.pages} 章',
            if (b.durationText.isNotEmpty) b.durationText,
            '${Fmt.count(b.play)} 播放',
          ].join(' · '),
          trailing: shelf.isOnShelf(b.bvid) ? '已在书架' : null,
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BookDetailPage(bvid: b.bvid),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUpList() {
    final follows = context.watch<FollowStore>();
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.only(top: 4, bottom: 16),
      itemCount: _ups.length + 2,
      itemBuilder: (context, i) {
        if (i == 0) return _buildResultsHeader();
        if (i == _ups.length + 1) return _buildFooter();
        final up = _ups[i - 1];
        final following = follows.isFollowing(up.mid);
        return ListTile(
          leading: CircleAvatar(
            radius: 22,
            backgroundColor: AppTheme.surfaceHigh,
            backgroundImage: up.face.isNotEmpty ? NetworkImage(up.face) : null,
            child: up.face.isEmpty
                ? Icon(Icons.person_rounded, color: AppTheme.toneBrand)
                : null,
          ),
          title: Text(
            up.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: AppTheme.textMain,
            ),
          ),
          subtitle: Text(
            [
              if (up.fans > 0) '${Fmt.count(up.fans)} 粉丝',
              if (up.sign.isNotEmpty) up.sign,
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: AppTheme.textSub),
          ),
          trailing: FilledButton.tonal(
            onPressed: () {
              HapticFeedback.selectionClick();
              follows.toggle(up);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(following ? '已取消关注 ${up.name}' : '已关注 ${up.name}'),
                  duration: const Duration(seconds: 1),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor:
                  following ? AppTheme.surfaceHigh : AppTheme.accentTint,
              foregroundColor:
                  following ? AppTheme.textSub : AppTheme.textMain,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              minimumSize: const Size(0, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: Text(
              following ? '已关注' : '关注',
              style: const TextStyle(fontSize: 12),
            ),
          ),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => UpHomePage(up: up)),
            );
          },
        );
      },
    );
  }

  Widget _buildResultsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text.rich(
        TextSpan(
          style: TextStyle(fontSize: 12.5, color: AppTheme.textSub),
          children: [
            const TextSpan(text: '“'),
            TextSpan(
              text: _controller.text.trim(),
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: AppTheme.toneBrand,
              ),
            ),
            const TextSpan(text: '” 的搜索结果'),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildFooter() {
    if (_loadingMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
              strokeWidth: 2.4,
              color: AppTheme.toneBrand,
            ),
          ),
        ),
      );
    }
    if (_noMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Center(
          child: Text(
            '— 已经到底啦 —',
            style: TextStyle(fontSize: 12, color: AppTheme.textHint),
          ),
        ),
      );
    }
    return const SizedBox(height: 12);
  }

  Widget _buildSuggest() {
    final history = context.watch<SearchHistoryStore>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
      children: [
        if (history.items.isNotEmpty) ...[
          _SectionHeader(
            title: '搜索历史',
            trailing: IconButton(
              tooltip: '清空历史',
              onPressed: () => _confirmClearHistory(context, history),
              icon: Icon(
                Icons.delete_outline_rounded,
                color: AppTheme.textSub,
                size: 19,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: history.items
                .map((k) => _KeywordChip(
                      label: k,
                      onTap: () => _searchWith(k),
                      onDelete: () => history.remove(k),
                    ))
                .toList(),
          ),
          const SizedBox(height: 24),
        ],
        const _SectionHeader(title: '热门搜索'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: DiscoverSeeds.hotKeys
              .asMap()
              .entries
              .map(
                (e) => _RankChip(
                  rank: e.key + 1,
                  label: e.value,
                  onTap: () => _searchWith(e.value),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const _SectionHeader({required this.title, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppTheme.textMain,
          ),
        ),
        const Spacer(),
        ?trailing,
      ],
    );
  }
}

class _TabToggle extends StatefulWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabToggle({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  State<_TabToggle> createState() => _TabToggleState();
}

class _TabToggleState extends State<_TabToggle> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      onFocusChange: (v) {
        if (mounted && v != _focused) setState(() => _focused = v);
      },
      borderRadius: BorderRadius.circular(15),
      child: FocusRing(
        focused: _focused,
        borderRadius: BorderRadius.circular(15),
        color: widget.active ? Colors.white : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: widget.active ? AppTheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(15),
            boxShadow: widget.active ? AppTheme.softShadow : null,
          ),
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: widget.active ? FontWeight.w600 : FontWeight.w400,
              color: widget.active ? AppTheme.textMain : AppTheme.textSub,
            ),
          ),
        ),
      ),
    );
  }
}

class _KeywordChip extends StatefulWidget {
  final String label;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  const _KeywordChip({
    required this.label,
    required this.onTap,
    this.onDelete,
  });

  @override
  State<_KeywordChip> createState() => _KeywordChipState();
}

class _KeywordChipState extends State<_KeywordChip> {
  bool _focused = false;
  bool _delFocused = false;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onTap,
      onFocusChange: (v) {
        if (mounted && v != _focused) setState(() => _focused = v);
      },
      borderRadius: BorderRadius.circular(20),
      child: FocusRing(
        focused: _focused,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.only(
            left: 14,
            right: widget.onDelete == null ? 14 : 6,
            top: 7,
            bottom: 7,
          ),
          decoration: BoxDecoration(
            color: AppTheme.surfaceHigh,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: TextStyle(fontSize: 13, color: AppTheme.textMain),
              ),
              if (widget.onDelete != null)
                InkWell(
                  onTap: widget.onDelete,
                  onFocusChange: (v) {
                    if (mounted && v != _delFocused) {
                      setState(() => _delFocused = v);
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: FocusRing(
                    focused: _delFocused,
                    borderRadius: BorderRadius.circular(11),
                    width: 1.5,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close_rounded,
                        size: 14,
                        color: AppTheme.textHint,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RankChip extends StatefulWidget {
  final int rank;
  final String label;
  final VoidCallback onTap;

  const _RankChip({
    required this.rank,
    required this.label,
    required this.onTap,
  });

  @override
  State<_RankChip> createState() => _RankChipState();
}

class _RankChipState extends State<_RankChip> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final rank = widget.rank;
    final label = widget.label;
    final top = rank <= 3;
    return InkWell(
      onTap: widget.onTap,
      onFocusChange: (v) {
        if (mounted && v != _focused) setState(() => _focused = v);
      },
      borderRadius: BorderRadius.circular(20),
      child: FocusRing(
        focused: _focused,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
          decoration: BoxDecoration(
            color: top ? AppTheme.accentTint : AppTheme.surfaceHigh,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$rank',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: top ? AppTheme.toneBrand : AppTheme.textHint,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: top ? FontWeight.w600 : FontWeight.w400,
                  color: AppTheme.textMain,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback? onTap;

  const _ErrorState({
    required this.icon,
    required this.message,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: AppTheme.textHint),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: AppTheme.textSub),
          ),
          if (onTap != null) ...[
            const SizedBox(height: 16),
            FilledButton(onPressed: onTap, child: const Text('重试')),
          ],
        ],
      ),
    );
  }
}
