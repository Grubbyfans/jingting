import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../widgets/tv_page_scaffold.dart';

/// 外观模式（独立页面）：实时预览 + 明暗模式 + 纯黑深色 + 主题色系 + 浅色纸感背景
class ThemePage extends StatelessWidget {
  const ThemePage({super.key});

  String _modeLabel(ThemeMode m) => switch (m) {
        ThemeMode.system => '跟随系统',
        ThemeMode.light => '浅色',
        ThemeMode.dark => '深色',
      };

  @override
  Widget build(BuildContext context) {
    final tc = ThemeController.instance;
    const modes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];

    return AnimatedBuilder(
      animation: tc,
      builder: (context, _) {
        final isDark = AppTheme.isDark;
        return TvPageScaffold(
          title: const Text('外观模式'),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
            children: [
              // 顶部实时预览卡片
              const _LivePreviewCard(),
              const SizedBox(height: 18),

              // 明暗模式 + 纯黑深色
              _SectionLabel('明暗模式'),
              _CardGroup(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    RadioGroup<ThemeMode>(
                      groupValue: tc.mode,
                      onChanged: (v) {
                        if (v != null) {
                          HapticFeedback.selectionClick();
                          tc.setMode(v);
                        }
                      },
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (int i = 0; i < modes.length; i++) ...[
                            RadioListTile<ThemeMode>(
                              value: modes[i],
                              activeColor: AppTheme.toneBrand,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 2,
                              ),
                              secondary: Icon(
                                switch (modes[i]) {
                                  ThemeMode.system =>
                                    Icons.brightness_auto_rounded,
                                  ThemeMode.light => Icons.light_mode_rounded,
                                  ThemeMode.dark => Icons.dark_mode_rounded,
                                },
                                size: 22,
                                color: AppTheme.textSub,
                              ),
                              title: Text(
                                _modeLabel(modes[i]),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: AppTheme.textMain,
                                ),
                              ),
                            ),
                            Divider(
                              height: 1,
                              indent: 58,
                              color: AppTheme.divider,
                            ),
                          ],
                        ],
                      ),
                    ),
                    SwitchListTile(
                      value: tc.amoled,
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        tc.setAmoled(v);
                      },
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      title: Text(
                        '纯黑深色 (AMOLED)',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textMain,
                        ),
                      ),
                      subtitle: Text(
                        '深色下背景压至纯黑，更省电护眼',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.textSub,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 主题色系（6 套，3x2 网格）
              _SectionLabel('主题色系'),
              _CardGroup(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 18, 12, 16),
                  child: GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 8,
                    childAspectRatio: 1.25,
                    children: [
                      for (final p in ThemePalette.values)
                        _PaletteSwatch(
                          palette: p,
                          selected: tc.palette == p,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            tc.setPalette(p);
                          },
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),

              // 浅色纸感背景（4 档）
              Row(
                children: [
                  _SectionLabel('浅色纸感背景'),
                  const Spacer(),
                  if (isDark)
                    Padding(
                      padding: const EdgeInsets.only(right: 4, bottom: 8),
                      child: Text(
                        '仅浅色模式生效',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textHint,
                        ),
                      ),
                    ),
                ],
              ),
              Opacity(
                opacity: isDark ? 0.5 : 1,
                child: _CardGroup(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 16,
                    ),
                    child: Row(
                      children: [
                        for (int i = 0; i < PaperTone.values.length; i++) ...[
                          Expanded(
                            child: _PaperSwatch(
                              tone: PaperTone.values[i],
                              selected: tc.paper == PaperTone.values[i],
                              onTap: () {
                                HapticFeedback.selectionClick();
                                tc.setPaper(PaperTone.values[i]);
                              },
                            ),
                          ),
                          if (i != PaperTone.values.length - 1)
                            const SizedBox(width: 10),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: AppTheme.textSub,
        ),
      ),
    );
  }
}

class _CardGroup extends StatelessWidget {
  final Widget child;
  const _CardGroup({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.softShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: child,
      ),
    );
  }
}

/// 顶部迷你实时预览卡，让用户直观感受当前色系、纸感底色与纯黑深色效果
class _LivePreviewCard extends StatelessWidget {
  const _LivePreviewCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        boxShadow: AppTheme.softShadow,
        border: AppTheme.isDark
            ? Border.all(color: AppTheme.divider, width: 0.6)
            : null,
      ),
      child: Row(
        children: [
          // 迷你书封占位
          Container(
            width: 48,
            height: 64,
            decoration: BoxDecoration(
              gradient: AppTheme.accentGradient,
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.headphones_rounded,
              size: 22,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '三体 · 黑暗森林',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textMain,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '第 12 章 · 面壁者',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.textSub,
                  ),
                ),
                const SizedBox(height: 9),
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: 0.56,
                    minHeight: 4,
                    backgroundColor: AppTheme.surfaceHigh,
                    valueColor: AlwaysStoppedAnimation(AppTheme.toneBrand),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: AppTheme.accent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              '继续',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PaletteSwatch extends StatelessWidget {
  final ThemePalette palette;
  final bool selected;
  final VoidCallback onTap;

  const _PaletteSwatch({
    required this.palette,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final swatchColor = AppTheme.isDark ? palette.accentSoft : palette.accent;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? swatchColor : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: swatchColor,
                shape: BoxShape.circle,
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: Colors.white,
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            palette.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? AppTheme.textMain : AppTheme.textSub,
            ),
          ),
        ],
      ),
    );
  }
}

class _PaperSwatch extends StatelessWidget {
  final PaperTone tone;
  final bool selected;
  final VoidCallback onTap;

  const _PaperSwatch({
    required this.tone,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? AppTheme.toneBrand : AppTheme.divider;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            children: [
              Container(
                height: 44,
                decoration: BoxDecoration(
                  color: tone.bg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: borderColor,
                    width: selected ? 1.8 : 0.8,
                  ),
                ),
                alignment: Alignment.center,
                child: Container(
                  width: 28,
                  height: 16,
                  decoration: BoxDecoration(
                    color: tone.surface,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(
                      color: tone.divider,
                      width: 0.6,
                    ),
                  ),
                ),
              ),
              if (selected)
                Positioned(
                  right: 4,
                  top: 4,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                      color: AppTheme.toneBrand,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_rounded,
                      size: 10,
                      color: Colors.white,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            tone.label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? AppTheme.textMain : AppTheme.textSub,
            ),
          ),
        ],
      ),
    );
  }
}
