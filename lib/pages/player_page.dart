import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/app_meta.dart';
import '../core/network/api_config.dart';
import '../core/storage/bookmark_store.dart';
import '../core/storage/shelf_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/tv_mode.dart';
import '../models/book.dart';
import '../models/chapter.dart';
import '../player/book_player.dart';
import '../utils/format.dart';
import '../widgets/book_cover.dart';
import 'book_detail_page.dart';
import 'cache_sheet.dart';
import 'sleep_timer_page.dart';

/// 全屏播放页：静读黛蓝素雅风格，支持底部滑入/下拉关闭、触觉反馈、目录自动定位
class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key});

  /// 从底部平滑滑入的播放页路由
  static Route<void> route() {
    return PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (_, _, _) => const PlayerPage(),
      transitionsBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        );
      },
    );
  }

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  double _dragValue = -1;
  bool _playFocused = false;
  double _dismissDrag = 0;

  BookPlayer? _playerRef;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _playerRef = context.read<BookPlayer>();
  }

  @override
  void dispose() {
    _playerRef?.flushProgress();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = context.watch<BookPlayer>();

    if (player.book == null || !player.loaded) {
      return Scaffold(
        backgroundColor: AppTheme.bg,
        appBar: AppBar(
          title: const Text('播放'),
          leading: IconButton(
            icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: player.loading
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppTheme.toneBrand),
                      const SizedBox(height: 16),
                      if (player.book != null)
                        Text(
                          player.book!.cleanTitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMain,
                          ),
                        ),
                      const SizedBox(height: 6),
                      Text(
                        '正在加载音频…',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSub,
                        ),
                      ),
                    ],
                  )
                : Text(
                    player.error ?? '尚未播放任何内容',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13.5, color: AppTheme.textSub),
                  ),
          ),
        ),
      );
    }

    final book = player.book!;
    final chapter = player.currentChapter;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onVerticalDragUpdate: (d) {
        if (_dragValue >= 0) return;
        if (d.delta.dy > 0) _dismissDrag += d.delta.dy;
      },
      onVerticalDragEnd: (d) {
        if (_dragValue >= 0) {
          _dismissDrag = 0;
          return;
        }
        final v = d.primaryVelocity ?? 0;
        if (_dismissDrag > 90 || v > 520) {
          HapticFeedback.selectionClick();
          Navigator.of(context).maybePop();
        }
        _dismissDrag = 0;
      },
      onVerticalDragCancel: () => _dismissDrag = 0,
      child: Scaffold(
        backgroundColor: AppTheme.bg,
        body: Stack(
          children: [
            Positioned.fill(
              child: book.pic.isEmpty
                  ? Container(color: AppTheme.surface)
                  : Image.network(
                      Book.normalizePic(book.pic),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          Container(color: AppTheme.surface),
                    ),
            ),
            Positioned.fill(
              child: BackdropFilter(
                filter: _playerBlur,
                child: DecoratedBox(
                  decoration: BoxDecoration(color: AppTheme.scrim),
                ),
              ),
            ),
            Material(
              type: MaterialType.transparency,
              child: SafeArea(child: _buildMain(player, book, chapter)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMain(BookPlayer player, Book book, Chapter? chapter) {
    return LayoutBuilder(
      builder: (context, cons) {
        final landscape =
            cons.maxWidth >= 700 && cons.maxWidth > cons.maxHeight;
        if (!landscape) {
          return Column(
            children: [
              _buildAppBar(player),
              Expanded(child: _buildCover(book)),
              _buildTitle(book, chapter),
              _buildProgress(player, chapter),
              _buildControls(player),
              _buildActionRow(player),
            ],
          );
        }
        return Column(
          children: [
            _buildAppBar(player),
            Expanded(
              child: Row(
                children: [
                  Expanded(flex: 5, child: _buildCover(book)),
                  Expanded(
                    flex: 6,
                    child: LayoutBuilder(
                      builder: (context, rc) {
                        final dense = rc.maxHeight < 560;
                        return Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 640),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildTitle(book, chapter, dense: dense),
                                _buildProgress(player, chapter, dense: dense),
                                _buildControls(player, dense: dense),
                                _buildActionRow(player, dense: dense),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static final ImageFilter _playerBlur = ImageFilter.blur(
    sigmaX: 40,
    sigmaY: 40,
  );

  Widget _buildAppBar(BookPlayer player) {
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
          color: AppTheme.textMain,
          onPressed: () => Navigator.of(context).pop(),
        ),
        const SizedBox(width: 4),
        Text(
          player.loading
              ? '加载中…'
              : player.isOffline
                  ? '离线播放中'
                  : '正在收听',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: player.isOffline ? AppTheme.toneBrand : AppTheme.textSub,
          ),
        ),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.share_outlined, size: 22),
          color: AppTheme.textSub,
          onPressed: () => _share(player),
        ),
      ],
    );
  }

  Future<void> _share(BookPlayer player) async {
    final b = player.book;
    if (b == null) return;
    final url = BiliEndpoints.video(b.bvid);
    try {
      await SharePlus.instance.share(
        ShareParams(
          subject: b.cleanTitle,
          text: '我在「${AppMeta.name}」收听《${b.cleanTitle}》\n'
              '原作品：$url',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('分享失败，请稍后重试')),
      );
    }
  }

  /// 目录弹窗：打开时自动滚动到当前播放章节，并支持正序/倒序切换
  void _showChapterSheet(BookPlayer player) {
    final chapters = player.chapters;
    if (chapters.isEmpty) return;
    final shelf = context.read<ShelfStore>();
    final bvid = player.book?.bvid ?? '';
    const itemExtent = 48.0;
    final initialOffset = math.max(0.0, (player.index - 2) * itemExtent);
    final scrollCtrl = ScrollController(initialScrollOffset: initialOffset);
    var reverse = false;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      scrollControlDisabledMaxHeightRatio: 0.8,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 2, 10, 8),
                    child: Row(
                      children: [
                        Icon(
                          Icons.format_list_bulleted_rounded,
                          size: 19,
                          color: AppTheme.toneBrand,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '目录 · ${chapters.length} 章',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setSheet(() => reverse = !reverse);
                          },
                          icon: Icon(
                            reverse
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                            size: 15,
                            color: AppTheme.textSub,
                          ),
                          label: Text(
                            reverse ? '倒序' : '正序',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSub,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: '从头播放',
                          icon: Icon(Icons.replay_rounded,
                              size: 20, color: AppTheme.textSub),
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(ctx).pop();
                            player.playChapterIndex(0);
                          },
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      shrinkWrap: true,
                      itemExtent: itemExtent,
                      itemCount: chapters.length,
                      itemBuilder: (ctx, idx) {
                        final i = reverse ? (chapters.length - 1 - idx) : idx;
                        final c = chapters[i];
                        final active = i == player.index;
                        final done =
                            bvid.isNotEmpty && shelf.isChapterDone(bvid, c.cid);
                        return ListTile(
                          dense: true,
                          leading: active
                              ? Icon(Icons.graphic_eq_rounded,
                                  size: 18, color: AppTheme.toneBrand)
                              : SizedBox(
                                  width: 22,
                                  child: done
                                      ? Icon(Icons.check_rounded,
                                          size: 15, color: AppTheme.textHint)
                                      : Text(
                                          '${i + 1}',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            color: AppTheme.textSub,
                                          ),
                                        ),
                                ),
                          title: Text(
                            '${c.page} · ${c.part}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w400,
                              color: active
                                  ? AppTheme.toneBrand
                                  : (done
                                      ? AppTheme.textHint
                                      : AppTheme.textMain),
                            ),
                          ),
                          trailing: Text(
                            c.durationText,
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textHint,
                            ),
                          ),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Navigator.of(ctx).pop();
                            player.playChapterIndex(i);
                          },
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(scrollCtrl.dispose);
  }

  Widget _buildCover(Book book) {
    final player = context.watch<BookPlayer>();
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 42),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: AppTheme.isDark ? 0.38 : 0.14),
                  blurRadius: 30,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                BookCover(
                  url: book.pic,
                  borderRadius: BorderRadius.circular(20),
                ),
                if (player.loading)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.38),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTitle(Book book, dynamic chapter, {bool dense = false}) {
    return Padding(
      padding: dense
          ? const EdgeInsets.fromLTRB(24, 2, 24, 2)
          : const EdgeInsets.fromLTRB(24, 8, 24, 4),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BookDetailPage(bvid: book.bvid),
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      book.cleanTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.chevron_right_rounded,
                      size: 18, color: AppTheme.textSub),
                ],
              ),
            ),
          ),
          SizedBox(height: dense ? 3 : 6),
          if (chapter != null)
            Text(
              '第 ${chapter.page} 章 · ${chapter.part}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: AppTheme.textSub),
            ),
        ],
      ),
    );
  }

  Widget _buildProgress(BookPlayer player, Chapter? chapter,
      {bool dense = false}) {
    return ValueListenableBuilder<Duration>(
      valueListenable: player.positionTick,
      builder: (context, tick, _) {
        final duration = player.currentDuration > Duration.zero
            ? player.currentDuration
            : Duration(seconds: chapter?.duration ?? 0);
        final position = _dragValue >= 0
            ? Duration(milliseconds: _dragValue.toInt())
            : tick;
        return _buildProgressContent(player, position, duration, dense: dense);
      },
    );
  }

  Widget _buildProgressContent(
      BookPlayer player, Duration position, Duration duration,
      {bool dense = false}) {
    final progress = duration.inMilliseconds > 0
        ? position.inMilliseconds / duration.inMilliseconds
        : 0.0;
    final dragging = _dragValue >= 0;
    return Padding(
      padding: dense
          ? const EdgeInsets.fromLTRB(20, 2, 20, 0)
          : const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Column(
        children: [
          // 拖动进度条时的目标时间浮层预览，避免手指遮挡时间
          AnimatedOpacity(
            duration: const Duration(milliseconds: 120),
            opacity: dragging ? 1 : 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              margin: const EdgeInsets.only(bottom: 2),
              decoration: BoxDecoration(
                color: AppTheme.accent,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                Fmt.duration(position),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3.5,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
              activeTrackColor: AppTheme.toneBrand,
              inactiveTrackColor: AppTheme.divider,
              thumbColor: AppTheme.toneBrand,
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
              overlayColor: AppTheme.toneBrand.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: progress.clamp(0.0, 1.0),
              onChangeStart: (_) {
                HapticFeedback.selectionClick();
                _dragValue = position.inMilliseconds.toDouble();
              },
              onChanged: (v) {
                setState(() {
                  _dragValue = v * duration.inMilliseconds;
                });
              },
              onChangeEnd: (v) {
                final target = Duration(
                    milliseconds: (v * duration.inMilliseconds).round());
                setState(() => _dragValue = -1);
                player.seek(target);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(Fmt.duration(position),
                    style: TextStyle(fontSize: 12, color: AppTheme.textSub)),
                Text(Fmt.duration(duration),
                    style: TextStyle(fontSize: 12, color: AppTheme.textSub)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls(BookPlayer player, {bool dense = false}) {
    final tv = TvMode.isTv(context);
    final ringSize = tv ? 84.0 : (dense ? 64.0 : 72.0);
    final ringRadius = tv ? 48.0 : (dense ? 36.0 : 40.0);
    final ringIcon = tv ? 50.0 : (dense ? 40.0 : 44.0);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: dense ? 4 : 14),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          IconButton(
            iconSize: tv ? 44 : 36,
            color: player.hasPrev ? AppTheme.textMain : AppTheme.textHint,
            icon: const Icon(Icons.skip_previous_rounded),
            onPressed: player.hasPrev
                ? () {
                    HapticFeedback.selectionClick();
                    player.previous();
                  }
                : null,
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: '后退 15 秒',
            onPressed: () {
              HapticFeedback.selectionClick();
              player.seekRelative(-15);
            },
            icon: _Seek15Icon(
              forward: false,
              color: AppTheme.textSub,
              size: tv ? 38 : 30,
            ),
          ),
          const SizedBox(width: 12),
          InkResponse(
            onTap: () {
              HapticFeedback.lightImpact();
              player.togglePlay();
            },
            radius: ringRadius,
            autofocus: tv,
            onFocusChange: (v) {
              if (mounted) setState(() => _playFocused = v);
            },
            child: Container(
              width: ringSize,
              height: ringSize,
              decoration: BoxDecoration(
                color: AppTheme.accent,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.accent.withValues(alpha: 0.30),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
                border: Border.all(
                  color: _playFocused ? Colors.white : Colors.transparent,
                  width: 3,
                ),
              ),
              child: Icon(
                player.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                color: Colors.white,
                size: ringIcon,
              ),
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            tooltip: '前进 15 秒',
            onPressed: () {
              HapticFeedback.selectionClick();
              player.seekRelative(15);
            },
            icon: _Seek15Icon(
              forward: true,
              color: AppTheme.textSub,
              size: tv ? 38 : 30,
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            iconSize: tv ? 44 : 36,
            color: player.hasNext ? AppTheme.textMain : AppTheme.textHint,
            icon: const Icon(Icons.skip_next_rounded),
            onPressed: player.hasNext
                ? () {
                    HapticFeedback.selectionClick();
                    player.next();
                  }
                : null,
          ),
        ],
      ),
    );
  }

  /// 紧凑规整的单行工具栏：图标在上、短文字在下
  Widget _buildActionRow(BookPlayer player, {bool dense = false}) {
    final bookmarkCount =
        context.watch<BookmarkStore>().countOf(player.book!.bvid);
    final sleepActive =
        player.stopAtChapterEnd || player.sleepRemaining > Duration.zero;
    return Padding(
      padding: EdgeInsets.fromLTRB(12, dense ? 2 : 6, 12, dense ? 6 : 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _toolBtn(
            icon: Icons.speed_rounded,
            label: player.rate != 1.0 ? player.rateLabel : '倍速',
            active: player.rate != 1.0,
            onTap: () => _showSpeedSheet(player),
          ),
          _toolBtn(
            icon: player.volumePct == 0
                ? Icons.volume_off_rounded
                : player.volumePct > 1.0
                    ? Icons.volume_up_rounded
                    : Icons.volume_down_rounded,
            label: player.volumePct != 1.0
                ? '${(player.volumePct * 100).round()}%'
                : '音量',
            active: player.volumePct != 1.0,
            onTap: () => _showVolumeSheet(player),
          ),
          _toolBtn(
            icon: Icons.format_list_bulleted_rounded,
            label: '目录',
            onTap: () => _showChapterSheet(player),
          ),
          _toolBtn(
            icon: bookmarkCount > 0
                ? Icons.bookmarks_rounded
                : Icons.bookmark_border_rounded,
            label: bookmarkCount > 0 ? '书签 $bookmarkCount' : '书签',
            active: bookmarkCount > 0,
            onTap: () => _showBookmarkSheet(player),
          ),
          _toolBtn(
            icon: sleepActive
                ? Icons.bedtime_rounded
                : Icons.bedtime_outlined,
            label: player.stopAtChapterEnd
                ? '播完停'
                : player.sleepRemaining > Duration.zero
                    ? Fmt.sleepText(player.sleepRemaining)
                    : '定时',
            active: sleepActive,
            onTap: () => _showSleepSheet(player),
          ),
          _toolBtn(
            icon: player.currentCached
                ? Icons.offline_pin_rounded
                : Icons.download_for_offline_outlined,
            label: player.currentCached ? '已缓存' : '缓存',
            active: player.currentCached,
            onTap: () => CacheSheet.show(context, book: player.book),
          ),
        ],
      ),
    );
  }

  Widget _toolBtn({
    required IconData icon,
    required String label,
    bool active = false,
    required VoidCallback onTap,
  }) {
    final color = active ? AppTheme.toneBrand : AppTheme.textSub;
    return Expanded(
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 22, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showVolumeSheet(BookPlayer player) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final pct = (player.volumePct * 100).round();
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          '音量',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMain,
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (pct > 100)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 1),
                            decoration: BoxDecoration(
                              color: AppTheme.accentTint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '增益',
                              style: TextStyle(
                                  fontSize: 10, color: AppTheme.toneBrand),
                            ),
                          ),
                        const Spacer(),
                        Text(
                          '$pct%',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: pct != 100
                                ? AppTheme.toneBrand
                                : AppTheme.textMain,
                          ),
                        ),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape:
                            const RoundSliderThumbShape(enabledThumbRadius: 7),
                        activeTrackColor: AppTheme.toneBrand,
                        inactiveTrackColor: AppTheme.divider,
                        thumbColor: AppTheme.toneBrand,
                        overlayShape:
                            const RoundSliderOverlayShape(overlayRadius: 16),
                        overlayColor:
                            AppTheme.toneBrand.withValues(alpha: 0.2),
                      ),
                      child: Slider(
                        min: 0,
                        max: BookPlayer.maxVolumePct,
                        divisions: 40,
                        value:
                            player.volumePct.clamp(0.0, BookPlayer.maxVolumePct),
                        onChanged: (v) {
                          player.setVolumePct(v);
                          setSheet(() {});
                        },
                      ),
                    ),
                    Text(
                      pct > 100
                          ? '超过 100% 为增益模式：适合音量偏小的音源，过大会破音'
                          : '拖动调节音量，最高可放大到 200%',
                      style: TextStyle(fontSize: 11, color: AppTheme.textHint),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final o in const [
                          (0.0, '静音'),
                          (0.5, '50%'),
                          (1.0, '100%'),
                          (1.5, '150%'),
                          (2.0, '200%'),
                        ])
                          ChoiceChip(
                            label: Text(
                              o.$2,
                              style: TextStyle(
                                fontSize: 12,
                                color: (player.volumePct - o.$1).abs() < 0.001
                                    ? Colors.white
                                    : AppTheme.textSub,
                              ),
                            ),
                            selected: (player.volumePct - o.$1).abs() < 0.001,
                            selectedColor: AppTheme.accent,
                            onSelected: (_) {
                              HapticFeedback.selectionClick();
                              player.setVolumePct(o.$1);
                              setSheet(() {});
                            },
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showBookmarkSheet(BookPlayer player) {
    final book = player.book;
    if (book == null) return;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      scrollControlDisabledMaxHeightRatio: 0.75,
      builder: (ctx) {
        return Consumer<BookmarkStore>(
          builder: (ctx, store, _) {
            final list = store.ofBook(book.bvid);
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 12, 0),
                    child: Row(
                      children: [
                        Icon(Icons.bookmarks_rounded,
                            size: 18, color: AppTheme.toneBrand),
                        const SizedBox(width: 8),
                        Text(
                          '播放书签',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textMain,
                          ),
                        ),
                        const Spacer(),
                        TextButton.icon(
                          onPressed: () async {
                            HapticFeedback.lightImpact();
                            final ok = await _addBookmarkNow(player, store);
                            if (!mounted) return;
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok ? '已记下当前进度' : '这里已经有书签了'),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          icon: Icon(Icons.bookmark_add_outlined,
                              size: 18, color: AppTheme.toneBrand),
                          label: Text(
                            '加书签',
                            style: TextStyle(
                                fontSize: 13, color: AppTheme.toneBrand),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (list.isEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                      child: Text(
                        '还没有书签。\n听到关键处点「加书签」，之后在这里一点就能跳回去。',
                        style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.textSub,
                            height: 1.6),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: list.length,
                        itemBuilder: (ctx, i) {
                          final b = list[i];
                          return ListTile(
                            dense: true,
                            leading: Icon(Icons.bookmark_rounded,
                                size: 18, color: AppTheme.toneBrand),
                            title: Text(
                              b.chapterTitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                  fontSize: 13.5, color: AppTheme.textMain),
                            ),
                            subtitle: Text(
                              '${b.positionText} · ${b.createdText}',
                              style: TextStyle(
                                  fontSize: 11.5, color: AppTheme.textHint),
                            ),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              Navigator.of(ctx).pop();
                              player.jumpToBookmark(b);
                            },
                            trailing: IconButton(
                              tooltip: '删除',
                              icon: Icon(Icons.delete_outline,
                                  size: 18, color: AppTheme.textSub),
                              onPressed: () => store.remove(b.id),
                            ),
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<bool> _addBookmarkNow(BookPlayer player, BookmarkStore store) async {
    final book = player.book;
    final chapter = player.currentChapter;
    if (book == null || chapter == null) return false;
    return store.add(
      bvid: book.bvid,
      cid: chapter.cid,
      bookTitle: book.cleanTitle,
      chapterTitle: '第 ${chapter.page} 章 · ${chapter.part}',
      positionMs: player.currentPosition.inMilliseconds,
    );
  }

  void _showSpeedSheet(BookPlayer player) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                    child: Row(
                      children: [
                        Text(
                          '播放速度',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textMain,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          '当前 ${player.rateLabel}',
                          style: TextStyle(
                              fontSize: 13, color: AppTheme.toneBrand),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (final r in BookPlayer.speedSteps)
                          _speedTile(ctx, player, setSheet, r),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _speedTile(
      BuildContext ctx, BookPlayer player, StateSetter setSheet, double r) {
    final active = (r - player.rate).abs() < 0.001;
    return ListTile(
      title: Text(
        _speedLabel(r),
        style: TextStyle(
          fontSize: 15,
          color: active ? AppTheme.toneBrand : AppTheme.textMain,
          fontWeight: active ? FontWeight.w700 : FontWeight.w400,
        ),
      ),
      trailing: active
          ? Icon(Icons.check_rounded, color: AppTheme.toneBrand)
          : null,
      onTap: () {
        HapticFeedback.selectionClick();
        player.setRate(r);
        setSheet(() {});
      },
    );
  }

  static String _speedLabel(double r) =>
      '${r % 1 == 0 ? r.toStringAsFixed(1) : r.toStringAsFixed(2).replaceAll(RegExp(r'0+$'), '')}x';

  void _showSleepSheet(BookPlayer player) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        const options = [
          (Duration.zero, '关闭'),
          (Duration(minutes: 10), '10 分钟'),
          (Duration(minutes: 20), '20 分钟'),
          (Duration(minutes: 30), '30 分钟'),
          (Duration(hours: 1), '1 小时'),
          (Duration(hours: 2), '2 小时'),
        ];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Text(
                      '睡眠定时',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.textMain,
                      ),
                    ),
                    const Spacer(),
                    if (player.sleepRemaining > Duration.zero)
                      Text(
                        '剩余 ${Fmt.sleepText(player.sleepRemaining)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.toneBrand,
                        ),
                      ),
                  ],
                ),
              ),
              SwitchListTile(
                value: ctx.watch<BookPlayer>().stopAtChapterEnd,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  player.setStopAtChapterEnd(v);
                },
                title: const Text('播完本集自动暂停', style: TextStyle(fontSize: 14.5)),
                subtitle:
                    const Text('本集播完即停，不自动播放下一集', style: TextStyle(fontSize: 12)),
                activeThumbColor: AppTheme.accent,
              ),
              Divider(height: 1, color: AppTheme.divider),
              ...options.map((o) {
                final isOff = o.$1 == Duration.zero;
                final selectedOff =
                    isOff && player.sleepRemaining <= Duration.zero;
                return ListTile(
                  title: Text(
                    o.$2,
                    style: TextStyle(
                      color: selectedOff
                          ? AppTheme.toneBrand
                          : AppTheme.textMain,
                    ),
                  ),
                  trailing: selectedOff
                      ? Icon(Icons.check_rounded, color: AppTheme.toneBrand)
                      : null,
                  onTap: () {
                    HapticFeedback.selectionClick();
                    if (o.$1 > Duration.zero) {
                      player.setSleepTimer(o.$1);
                    } else {
                      player.cancelSleepTimer();
                    }
                    Navigator.of(ctx).pop();
                  },
                );
              }),
              Divider(height: 1, color: AppTheme.divider),
              ListTile(
                leading: Icon(Icons.edit_calendar_rounded,
                    size: 20, color: AppTheme.toneBrand),
                title: Text('自定义时长',
                    style: TextStyle(color: AppTheme.textMain, fontSize: 14.5)),
                trailing: Icon(Icons.chevron_right_rounded,
                    color: AppTheme.textHint),
                onTap: () {
                  Navigator.of(ctx).pop();
                  SleepTimerPage.showCustomSleepDialog(context, player);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _Seek15Icon extends StatelessWidget {
  final bool forward;
  final Color color;
  final double size;
  const _Seek15Icon(
      {required this.forward, required this.color, this.size = 30});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: forward ? math.pi : 0,
            child: Icon(Icons.replay_rounded, size: size, color: color),
          ),
          Text(
            '15',
            style: TextStyle(
              fontSize: size * 0.3,
              fontWeight: FontWeight.w700,
              color: color,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}
