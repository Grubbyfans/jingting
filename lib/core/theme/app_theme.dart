import 'package:flutter/material.dart';

/// 主题色系：6 套低饱和东方/素雅配色，双模式下均保证可读性。
enum ThemePalette {
  indigo(
    label: '黛蓝',
    accent: Color(0xFF4E5D82),
    accentDeep: Color(0xFF394666),
    accentSoft: Color(0xFF7D91BF),
    onAccentDark: Color(0xFF9FB2DA),
    tintLight: Color(0xFFE3E7F2),
    tintDark: Color(0xFF252B3D),
  ),
  pine(
    label: '松烟青',
    accent: Color(0xFF4A6B62),
    accentDeep: Color(0xFF36514A),
    accentSoft: Color(0xFF7CA498),
    onAccentDark: Color(0xFF95BEB1),
    tintLight: Color(0xFFE2ECE8),
    tintDark: Color(0xFF1F2D29),
  ),
  tea(
    label: '宣纸茶',
    accent: Color(0xFF7A634E),
    accentDeep: Color(0xFF5D4A39),
    accentSoft: Color(0xFFB3967C),
    onAccentDark: Color(0xFFCBB199),
    tintLight: Color(0xFFEDE6DE),
    tintDark: Color(0xFF2D251E),
  ),
  plum(
    label: '暮山紫',
    accent: Color(0xFF6B5B82),
    accentDeep: Color(0xFF514366),
    accentSoft: Color(0xFFA08EBD),
    onAccentDark: Color(0xFFB9A8D3),
    tintLight: Color(0xFFEAE5F0),
    tintDark: Color(0xFF292333),
  ),
  slate(
    label: '海盐灰',
    accent: Color(0xFF556878),
    accentDeep: Color(0xFF3E4E5B),
    accentSoft: Color(0xFF8AA1B4),
    onAccentDark: Color(0xFFA4B9CA),
    tintLight: Color(0xFFE4EAEE),
    tintDark: Color(0xFF222A31),
  ),
  cinnabar(
    label: '淡朱砂',
    accent: Color(0xFF8E5A54),
    accentDeep: Color(0xFF6E433E),
    accentSoft: Color(0xFFC58D86),
    onAccentDark: Color(0xFFD8A6A0),
    tintLight: Color(0xFFF1E4E2),
    tintDark: Color(0xFF322220),
  );

  final String label;
  final Color accent;
  final Color accentDeep;
  final Color accentSoft;
  final Color onAccentDark;
  final Color tintLight;
  final Color tintDark;

  const ThemePalette({
    required this.label,
    required this.accent,
    required this.accentDeep,
    required this.accentSoft,
    required this.onAccentDark,
    required this.tintLight,
    required this.tintDark,
  });

  static ThemePalette fromName(String? name) => ThemePalette.values.firstWhere(
        (e) => e.name == name,
        orElse: () => ThemePalette.indigo,
      );
}

/// 浅色模式纸感背景：素白 / 暖纸 / 羊皮 / 青瓷。
enum PaperTone {
  pure(
    label: '素白',
    bg: Color(0xFFF4F5F9),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEBEEF5),
    divider: Color(0xFFE5E8F0),
    textMain: Color(0xFF1C1F26),
    textSub: Color(0xFF626A7C),
    textHint: Color(0xFF9198A8),
    navBar: Color(0xFFF2F3F8),
  ),
  warm(
    label: '暖纸',
    bg: Color(0xFFF6F1E7),
    surface: Color(0xFFFFFDF8),
    surfaceHigh: Color(0xFFEDE6D9),
    divider: Color(0xFFE4DDD0),
    textMain: Color(0xFF28231D),
    textSub: Color(0xFF6B6155),
    textHint: Color(0xFF9B9184),
    navBar: Color(0xFFF2ECE0),
  ),
  parchment(
    label: '羊皮',
    bg: Color(0xFFEFE6D5),
    surface: Color(0xFFF9F3E6),
    surfaceHigh: Color(0xFFE5D9C4),
    divider: Color(0xFFDAD0BC),
    textMain: Color(0xFF2B241A),
    textSub: Color(0xFF6D614F),
    textHint: Color(0xFF998C78),
    navBar: Color(0xFFEAE0CC),
  ),
  celadon(
    label: '青瓷',
    bg: Color(0xFFEFF4F2),
    surface: Color(0xFFF8FCFA),
    surfaceHigh: Color(0xFFE3ECE8),
    divider: Color(0xFFD9E4DF),
    textMain: Color(0xFF1D2623),
    textSub: Color(0xFF5A6B65),
    textHint: Color(0xFF889993),
    navBar: Color(0xFFEAF0ED),
  );

  final String label;
  final Color bg;
  final Color surface;
  final Color surfaceHigh;
  final Color divider;
  final Color textMain;
  final Color textSub;
  final Color textHint;
  final Color navBar;

  const PaperTone({
    required this.label,
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.divider,
    required this.textMain,
    required this.textSub,
    required this.textHint,
    required this.navBar,
  });

  static PaperTone fromName(String? name) => PaperTone.values.firstWhere(
        (e) => e.name == name,
        orElse: () => PaperTone.pure,
      );
}

/// 静听视觉主题：参考静读的素雅留白风格，支持明暗模式、纯黑深色（AMOLED）、
/// 6 套主题色系以及 4 档浅色纸感背景。
///
/// 颜色通过 getter 动态返回，由 [AppTheme.mode]、[AppTheme.palette]、
/// [AppTheme.paper]、[AppTheme.amoled]（与 [ThemeController] 同步）决定。
/// 组件在构建时读取即可自动跟随。
class AppTheme {
  AppTheme._();

  static ThemeMode mode = ThemeMode.dark;
  static ThemePalette palette = ThemePalette.indigo;
  static PaperTone paper = PaperTone.pure;
  static bool amoled = false;

  static bool get isDark {
    if (mode == ThemeMode.dark) return true;
    if (mode == ThemeMode.light) return false;
    final d = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    return d == Brightness.dark;
  }

  // ---- 品牌色（随 [palette] 切换）----
  /// 主品牌色（按钮、选中强调等）
  static Color get accent => palette.accent;

  /// 深色端点（渐变端点 / 按压态）
  static Color get accentDeep => palette.accentDeep;

  /// 柔和提亮色（深色模式辅强调）
  static Color get accentSoft => palette.accentSoft;

  /// 沉紫（睡眠定时等柔和辅助强调）
  static const Color accentViolet = Color(0xFF6B658E);

  /// 丁香灰（柔和辅助色）
  static const Color accentLilac = Color(0xFF838CA8);

  /// 浅色选中底 / 柔和高亮
  static Color get accentIce => palette.tintLight;

  /// 素白（深色正文 / 浅色背景）
  static const Color accentMoon = Color(0xFFF4F5F9);

  /// 墨蓝黑（浅色正文 / 启动页深底）
  static const Color accentNavy = Color(0xFF1C212D);

  /// 品牌渐变
  static LinearGradient get accentGradient => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [accentDeep, accent],
      );

  /// 品牌渐变 2：主色 → 沉紫
  static LinearGradient get accentGradientViolet => LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [accent, accentViolet],
      );

  // ---- 表面与文字（随明暗、纸感背景、AMOLED 切换）----
  static Color get bg =>
      isDark ? (amoled ? const Color(0xFF000000) : const Color(0xFF101218)) : paper.bg;
  static Color get surface =>
      isDark ? (amoled ? const Color(0xFF111318) : const Color(0xFF181B24)) : paper.surface;
  static Color get surfaceHigh =>
      isDark ? (amoled ? const Color(0xFF1B1E26) : const Color(0xFF222633)) : paper.surfaceHigh;
  static Color get divider =>
      isDark ? (amoled ? const Color(0xFF232733) : const Color(0xFF2A2F40)) : paper.divider;
  static Color get textMain =>
      isDark ? const Color(0xFFECEEF4) : paper.textMain;
  static Color get textSub =>
      isDark ? const Color(0xFF9AA3B5) : paper.textSub;
  static Color get textHint =>
      isDark ? const Color(0xFF6D7689) : paper.textHint;

  /// 柔和的强调色容器底（导航选中胶囊、筛选标签、按钮衬底）
  static Color get accentTint => isDark ? palette.tintDark : palette.tintLight;

  /// 播放页背景模糊遮罩
  static Color get scrim => isDark
      ? (amoled ? const Color(0xD4000000) : const Color(0xCC101218))
      : paper.bg.withValues(alpha: 0.94);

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
  /// 品牌主色：主入口图标与强调文字
  static Color get toneBrand => isDark ? palette.accentSoft : palette.accent;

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
  static Color get toneIce => isDark ? palette.accentSoft : palette.accent;

  /// 墨灰 / 素白：关于我们
  static Color get toneInk =>
      isDark ? const Color(0xFFD8DCE6) : const Color(0xFF2F3545);

  /// 深强调色：检查更新
  static Color get toneDeep =>
      isDark ? palette.onAccentDark : palette.accentDeep;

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
    Color navBar,
    Color onAccentText,
  }) _dark() => (
        bg: amoled ? const Color(0xFF000000) : const Color(0xFF101218),
        surface: amoled ? const Color(0xFF111318) : const Color(0xFF181B24),
        surfaceHigh: amoled ? const Color(0xFF1B1E26) : const Color(0xFF222633),
        divider: amoled ? const Color(0xFF232733) : const Color(0xFF2A2F40),
        textMain: const Color(0xFFECEEF4),
        textSub: const Color(0xFF9AA3B5),
        textHint: const Color(0xFF6D7689),
        tint: palette.tintDark,
        navBar: amoled ? const Color(0xFF050608) : const Color(0xFF141720),
        onAccentText: palette.onAccentDark,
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
    Color navBar,
    Color onAccentText,
  }) _light() => (
        bg: paper.bg,
        surface: paper.surface,
        surfaceHigh: paper.surfaceHigh,
        divider: paper.divider,
        textMain: paper.textMain,
        textSub: paper.textSub,
        textHint: paper.textHint,
        tint: palette.tintLight,
        navBar: paper.navBar,
        onAccentText: palette.accent,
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
      Color navBar,
      Color onAccentText,
    }) c,
  ) {
    final p = palette;
    final scheme = ColorScheme.fromSeed(
      seedColor: p.accent,
      brightness: b,
    ).copyWith(
      primary: c.onAccentText,
      onPrimary: Colors.white,
      primaryContainer: c.tint,
      onPrimaryContainer: c.textMain,
      secondary: p.accentSoft,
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
      focusColor: p.accent.withValues(alpha: 0.2),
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
        backgroundColor: c.navBar,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: c.tint,
        height: 66,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? p.accent.withValues(alpha: 0.18)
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
          backgroundColor: p.accent,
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
                ? p.accent.withValues(alpha: 0.18)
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
          borderSide: BorderSide(color: p.accent, width: 1.2),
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
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? Colors.white
              : c.textHint,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? p.accent
              : c.surfaceHigh,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}
