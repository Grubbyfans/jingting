import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../core/theme/theme_controller.dart';
import '../widgets/tv_page_scaffold.dart';

/// 外观模式（独立页面）：跟随系统 / 浅色 / 深色（静读大圆角卡片风格）
class ThemePage extends StatelessWidget {
  const ThemePage({super.key});

  String _label(ThemeMode m) => switch (m) {
        ThemeMode.system => '跟随系统',
        ThemeMode.light => '浅色',
        ThemeMode.dark => '深色',
      };

  String _desc(ThemeMode m) => switch (m) {
        ThemeMode.system => '自动匹配系统深色/浅色外观',
        ThemeMode.light => '素白黛蓝，适合白天',
        ThemeMode.dark => '沉静墨蓝，适合夜间收听',
      };

  @override
  Widget build(BuildContext context) {
    final tc = ThemeController.instance;
    const modes = [ThemeMode.system, ThemeMode.light, ThemeMode.dark];

    return TvPageScaffold(
      title: const Text('外观模式'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          AnimatedBuilder(
            animation: tc,
            builder: (context, _) {
              return Container(
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(AppTheme.cardRadius),
                  boxShadow: AppTheme.softShadow,
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  color: Colors.transparent,
                  child: RadioGroup<ThemeMode>(
                    groupValue: tc.mode,
                    onChanged: (v) {
                      if (v != null) tc.setMode(v);
                    },
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (int i = 0; i < modes.length; i++) ...[
                          RadioListTile<ThemeMode>(
                            value: modes[i],
                            activeColor: AppTheme.toneBrand,
                            secondary: Icon(
                              switch (modes[i]) {
                                ThemeMode.system =>
                                  Icons.brightness_auto_rounded,
                                ThemeMode.light => Icons.light_mode_rounded,
                                ThemeMode.dark => Icons.dark_mode_rounded,
                              },
                              color: AppTheme.textSub,
                            ),
                            title: Text(
                              _label(modes[i]),
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textMain,
                              ),
                            ),
                            subtitle: Text(
                              _desc(modes[i]),
                              style: TextStyle(
                                fontSize: 12.5,
                                color: AppTheme.textSub,
                              ),
                            ),
                          ),
                          if (i != modes.length - 1)
                            Divider(
                              height: 1,
                              indent: 64,
                              color: AppTheme.divider,
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
