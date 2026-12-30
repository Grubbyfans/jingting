import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_theme.dart';
import '../player/book_player.dart';
import '../widgets/tv_page_scaffold.dart';

/// 睡眠定时（独立页面）：静读分组纯白大圆角卡片风格
class SleepTimerPage extends StatelessWidget {
  const SleepTimerPage({super.key});

  static const _options = [
    (Duration.zero, '关闭定时'),
    (Duration(minutes: 10), '10 分钟'),
    (Duration(minutes: 15), '15 分钟'),
    (Duration(minutes: 30), '30 分钟'),
    (Duration(minutes: 45), '45 分钟'),
    (Duration(minutes: 60), '60 分钟'),
    (Duration(hours: 2), '2 小时'),
  ];

  @override
  Widget build(BuildContext context) {
    final player = context.watch<BookPlayer>();
    final hasTimer = player.sleepRemaining > Duration.zero;
    final loaded = player.loaded;

    return TvPageScaffold(
      title: const Text('睡眠定时'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
        children: [
          if (!loaded)
            _banner(
              icon: Icons.info_outline_rounded,
              color: AppTheme.textSub,
              text: '当前未播放内容，先开始听一本书再设置定时',
            )
          else if (hasTimer)
            _banner(
              icon: Icons.timer_rounded,
              color: AppTheme.toneBrand,
              text: '已开启定时 · 距自动暂停还剩 ${_remainingText(player.sleepRemaining)}',
            ),
          _groupCard(
            title: '定时时长',
            children: [
              for (int i = 0; i < _options.length; i++) ...[
                _optionTile(context, player, _options[i].$1, _options[i].$2,
                    hasTimer: hasTimer, loaded: loaded),
                if (i != _options.length - 1)
                  Divider(
                    height: 1,
                    indent: 20,
                    endIndent: 16,
                    color: AppTheme.divider,
                  ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          _groupCard(
            title: '更多选项',
            children: [
              SwitchListTile(
                value: player.stopAtChapterEnd,
                onChanged: (v) {
                  HapticFeedback.selectionClick();
                  player.setStopAtChapterEnd(v);
                },
                title: Text(
                  '播完本集自动暂停',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textMain,
                  ),
                ),
                subtitle: Text(
                  '本集播完即停，不自动播放下一集',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                ),
                activeThumbColor: AppTheme.accent,
              ),
              Divider(
                height: 1,
                indent: 20,
                endIndent: 16,
                color: AppTheme.divider,
              ),
              ListTile(
                leading: Icon(
                  Icons.edit_calendar_rounded,
                  size: 20,
                  color: loaded ? AppTheme.toneBrand : AppTheme.textHint,
                ),
                title: Text(
                  '自定义时长',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                    color: loaded ? AppTheme.textMain : AppTheme.textHint,
                  ),
                ),
                subtitle: Text(
                  '按分钟设置，1 ~ 720 分钟',
                  style: TextStyle(fontSize: 12, color: AppTheme.textSub),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: AppTheme.textHint,
                ),
                onTap: loaded ? () => _pickCustom(context, player) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _banner({
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.accentTint,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppTheme.textMain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _optionTile(
    BuildContext context,
    BookPlayer player,
    Duration d,
    String label, {
    required bool hasTimer,
    required bool loaded,
  }) {
    final isOff = d == Duration.zero;
    final selectedOff = isOff && !hasTimer;
    final enabled = loaded || isOff;
    return ListTile(
      enabled: enabled,
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: selectedOff ? FontWeight.w600 : FontWeight.w400,
          color: enabled ? AppTheme.textMain : AppTheme.textHint,
        ),
      ),
      trailing: selectedOff
          ? Icon(Icons.check_rounded, color: AppTheme.toneBrand, size: 20)
          : isOff
              ? null
              : Icon(
                  Icons.bedtime_outlined,
                  size: 19,
                  color: enabled ? AppTheme.textSub : AppTheme.textHint,
                ),
      onTap: () {
        HapticFeedback.selectionClick();
        final messenger = ScaffoldMessenger.of(context);
        if (!loaded && !isOff) {
          messenger.showSnackBar(
            const SnackBar(content: Text('先开始听一本书再设定吧')),
          );
          return;
        }
        if (isOff) {
          player.cancelSleepTimer();
          messenger.showSnackBar(
            const SnackBar(content: Text('已关闭睡眠定时')),
          );
        } else {
          player.setSleepTimer(d);
          messenger.showSnackBar(
            SnackBar(content: Text('$label后自动暂停收听')),
          );
        }
      },
    );
  }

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
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSub,
                ),
              ),
            ),
            ...children,
            const SizedBox(height: 4),
          ],
        ),
      ),
    );
  }

  Future<void> _pickCustom(BuildContext context, BookPlayer player) async {
    await showCustomSleepDialog(context, player);
  }

  /// 复用给播放页睡眠弹窗使用
  static Future<void> showCustomSleepDialog(
      BuildContext context, BookPlayer player) async {
    if (!player.loaded) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('先开始听一本书再设定吧')),
      );
      return;
    }
    final controller = TextEditingController(
      text: player.sleepRemaining > Duration.zero
          ? '${player.sleepRemaining.inMinutes.clamp(1, 720)}'
          : '20',
    );
    final minutes = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text('自定义睡眠定时',
            style: TextStyle(color: AppTheme.textMain, fontSize: 17)),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          style: TextStyle(color: AppTheme.textMain),
          decoration: InputDecoration(
            suffixText: '分钟',
            hintText: '例如 25',
            helperText: '1 ~ 720 分钟',
            helperStyle: TextStyle(fontSize: 11, color: AppTheme.textHint),
          ),
          onSubmitted: (v) {
            final m = int.tryParse(v.trim());
            if (m != null && m > 0 && m <= 720) Navigator.of(ctx).pop(m);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('取消', style: TextStyle(color: AppTheme.textSub)),
          ),
          TextButton(
            onPressed: () {
              final m = int.tryParse(controller.text.trim());
              Navigator.of(ctx).pop(m);
            },
            child: Text('确定', style: TextStyle(color: AppTheme.toneBrand)),
          ),
        ],
      ),
    );
    controller.dispose();
    if (minutes == null) return;
    if (minutes <= 0 || minutes > 720) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请输入 1 ~ 720 之间的分钟数')),
      );
      return;
    }
    player.setSleepTimer(Duration(minutes: minutes));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$minutes 分钟后自动暂停收听')),
    );
  }

  static String _remainingText(Duration r) {
    if (r.inHours > 0) return '${r.inHours} 小时 ${r.inMinutes % 60} 分钟';
    if (r.inMinutes > 0) return '${r.inMinutes} 分钟';
    return '${r.inSeconds} 秒';
  }
}
