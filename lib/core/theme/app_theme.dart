import 'package:flutter/material.dart';

/// 静听视觉主题：参考静读的素雅黛蓝 + 纸感留白风格，支持浅色 / 深色双模式。
///
/// 主色调为低饱和黛蓝（`#4E5D82`），浅色采用素白微灰底（`#F4F5F9`）搭配纯白大圆角卡片，
/// 深色采用沉静墨蓝底（`#101218`）搭配深石板灰卡片（`#181B24`）。
///
/// 颜色通过 getter 动态返回，由 [AppTheme.mode]（与 [ThemeController.mode] 同步）
/// 决定取哪套。组件在构建时读取即可自动跟随。
class AppTheme {
  AppTheme._();

  static ThemeMode mode = ThemeMode.dark;

  static bool get isDark {
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    final d = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return d == Brightness.dark;
  }

  // ---- 品牌色（黛蓝系，克制低饱和）----
  /// 主品牌色：黛蓝（按钮、选中强调等）
  static const Color accent = Color(0xFF4E5D82);

  /// 深黛蓝（渐变端点 / 按压态）
  static const Color accentDeep = Color(0xFF394666);

  /// 雾蓝（柔和高光 / 深色模式辅强调）
  static const Color accentSoft = Color(0xFF7D91BF);

  /// 沉紫（睡眠定时等柔和辅助强调）
  static const Color accentViolet = Color(0xFF6B658E);

  /// 丁香灰（柔和辅助色）
  static const Color accentLilac = Color(0xFF838CA8);

  /// 雾蓝灰（浅色选中底 / 柔和高亮）
  static const Color accentIce = Color(0xFFE3E7F2);

  /// 素白（深色正文 / 浅色背景）
  static const Color accentMoon = Color(0xFFF4F5F9);

  /// 墨蓝黑（浅色正文 / 启动页深底）
  static const Color accentNavy = Color(0xFF1C212D);

  /// 品牌渐变：深黛蓝 → 黛蓝
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accentDeep, accent],
  );

  /// 品牌渐变 2：黛蓝 → 沉紫
  static const LinearGradient accentGradientViolet = LinearGradient(
    begin: Alignment.bottomLeft,
    end: Alignment.topRight,
    colors: [accent, accentViolet],
  );

  // ---- 表面与文字（随明暗切换）----
  static Color get bg =>
      isDark ? const Color(0xFF101218) : const Color(0xFFF4F5F9);
  static Color get surface =>
      isDark ? const Color(0xFF181B24) : const Color(0xFFFFFFFF);
  static Color get surfaceHigh =>
      isDark ? const Color(0xFF222633) : const Color(0xFFEBEEF5);
  static Color get divider =>
      isDark ? const Color(0xFF2A2F40) : const Color(0xFFE5E8F0);
  static Color get textMain =>
      isDark ? const Color(0xFFECEEF4) : const Color(0xFF1C1F26);
  static Color get textSub =>
      isDark ? const Color(0xFF9AA3B5) : const Color(0xFF626A7C);
  static Color get textHint =>
      isDark ? const Color(0xFF6D7689) : const Color(0xFF9198A8);

  /// 柔和的强调色容器底（导航选中胶囊、筛选标签、按钮衬底）
  static Color get accentTint =>
      isDark ? const Color(0xFF252B3D) : const Color(0xFFE3E7F2);

  /// 播放页背景模糊遮罩
  static Color get scrim =>
      isDark ? const Color(0xCC101218) : const Color(0xEFF4F5F9);

  /// 统一卡片圆角（对齐静读大圆角分组风格）
  static const double cardRadius = 18;

  /// 柔和卡片阴影（浅色下极轻层次，深色下无阴影）
  static List<BoxShadow> get softShadow => isDark
      ? const []
      : [
          BoxShadow(
            color: const Color(0xFF1C212D).withValues(alpha: 0.035),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ];

  // ---- 语义化图标双模式取色（浅色沉稳、深色提亮，保证可读性）----
  /// 品牌黛蓝：主入口图标与强调文字
  static Color get toneBrand => isDark ? accentSoft : accent;

  /// 石板青：最近收听 / 关注
  static Color get toneCyan =>
      isDark ? const Color(0xFF7FA6BE) : const Color(0xFF476D84);

  /// 沉紫：睡眠定时
  static Color get toneViolet =>
      isDark ? const Color(0xFF9A92C2) : accentViolet;

  /// 丁香灰：外观模式 / 书签
  static Color get toneLilac =>
      isDark ? const Color(0xFFA0A8C4) : const Color(0xFF5F6887);

  /// 雾灰蓝：系统设置 / 离线缓存
  static Color get toneIce =>
      isDark ? const Color(0xFF8FA1C2) : const Color(0xFF4E5D82);

  /// 墨灰 / 素白：关于我们
  static Color get toneInk =>
      isDark ? const Color(0xFFD8DCE6) : const Color(0xFF2F3545);

  /// 深蓝灰：检查更新
  static Color get toneDeep =>
      isDark ? const Color(0xFF87A0CA) : accentDeep;

  static ThemeData dark() => _build(Brightness.dark, _dark());

  static ThemeData light() => _build(Brightness.light, _light());

  static ({
    Color bg,
    Color surface,
    Color surfaceHigh,
    Color divider,
    Color textMain,
    Color textSub,
    Color textHint,
    Color tint,
    Color onAccentText,
  }) _dark() => (
        bg: const Color(0xFF101218),
        surface: const Color(0xFF181B24),
        surfaceHigh: const Color(0xFF222633),
        divider: const Color(0xFF2A2F40),
        textMain: const Color(0xFFECEEF4),
        textSub: const Color(0xFF9AA3B5),
        textHint: const Color(0xFF6D7689),
        tint: const Color(0xFF252B3D),
        onAccentText: const Color(0xFF9FB2DA),
      );

  static ({
    Color bg,
    Color surface,
    Color surfaceHigh,
    Color divider,
    Color textMain,
    Color textSub,
    Color textHint,
    Color tint,
    Color onAccentText,
  }) _light() => (
        bg: const Color(0xFFF4F5F9),
        surface: const Color(0xFFFFFFFF),
        surfaceHigh: const Color(0xFFEBEEF5),
        divider: const Color(0xFFE5E8F0),
        textMain: const Color(0xFF1C1F26),
        textSub: const Color(0xFF626A7C),
        textHint: const Color(0xFF9198A8),
        tint: const Color(0xFFE3E7F2),
        onAccentText: accent,
      );

  static ThemeData _build(
    Brightness b,
    ({
      Color bg,
      Color surface,
      Color surfaceHigh,
      Color divider,
      Color textMain,
      Color textSub,
      Color textHint,
      Color tint,
      Color onAccentText,
    }) c,
  ) {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: b,
    ).copyWith(
      primary: c.onAccentText,
      onPrimary: Colors.white,
      primaryContainer: c.tint,
      onPrimaryContainer: c.textMain,
      secondary: accentSoft,
      onSecondary: c.textMain,
      tertiary: accentViolet,
      onTertiary: Colors.white,
      surface: c.surface,
      onSurface: c.textMain,
      surfaceContainerHighest: c.surfaceHigh,
      onSurfaceVariant: c.textSub,
      outline: c.divider,
      outlineVariant: c.divider,
      error: const Color(0xFFD9534F),
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: b,
      scaffoldBackgroundColor: c.bg,
      splashFactory: InkSparkle.splashFactory,
      focusColor: accent.withValues(alpha: 0.2),
    );

    return base.copyWith(
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: c.textMain,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
        ),
        iconTheme: IconThemeData(color: c.textMain),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        indicatorColor: c.textMain,
        indicatorSize: TabBarIndicatorSize.label,
        labelColor: c.textMain,
        unselectedLabelColor: c.textSub,
        dividerColor: Colors.transparent,
        labelStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
        unselectedLabelStyle: const TextStyle(fontSize: 15),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: b == Brightness.dark
            ? const Color(0xFF141720)
            : const Color(0xFFF2F3F8),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: c.tint,
        height: 66,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? accent.withValues(alpha: 0.18)
              : null,
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w400,
            color:
                states.contains(WidgetState.selected) ? c.textMain : c.textSub,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color:
                states.contains(WidgetState.selected) ? c.textMain : c.textSub,
            size: 24,
          ),
        ),
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: c.surface,
        indicatorColor: c.tint,
        selectedIconTheme: IconThemeData(color: c.textMain, size: 24),
        unselectedIconTheme: IconThemeData(color: c.textSub, size: 24),
        selectedLabelTextStyle: TextStyle(
          color: c.textMain,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: TextStyle(color: c.textSub, fontSize: 13),
      ),
      dividerTheme: DividerThemeData(color: c.divider, thickness: 0.7),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ).copyWith(
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? Colors.white.withValues(alpha: 0.28)
                : null,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.textMain,
          side: BorderSide(color: c.divider),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          overlayColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.focused)
                ? accent.withValues(alpha: 0.18)
                : null,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surfaceHigh,
        hintStyle: TextStyle(color: c.textHint, fontSize: 14),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(26),
          borderSide: const BorderSide(color: accent, width: 1.2),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor:
            b == Brightness.dark ? c.surfaceHigh : const Color(0xFF262B38),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 13.5),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.onAccentText,
        circularTrackColor: c.surfaceHigh,
        linearTrackColor: c.divider,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.textSub,
        textColor: c.textMain,
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surfaceHigh,
        selectedColor: c.tint,
        labelStyle: TextStyle(color: c.textMain, fontSize: 13),
        side: BorderSide.none,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
      ),
    );
  }
}
