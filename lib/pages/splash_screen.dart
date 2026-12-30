import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';

/// 启动页：与新图标一致的黛蓝渐变底 + LOGO + 简洁文案
///
/// 纯展示组件：耗时初始化由上层（AbTingShuApp）在后台执行，完成后切换首页。
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _fade;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
      value: 1,
    );
  }

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = CurvedAnimation(parent: _fade, curve: Curves.easeOutCubic);
    return Scaffold(
      backgroundColor: AppTheme.accentDeep,
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF2B3550),
                  Color(0xFF3E4C6E),
                  Color(0xFF4E5D82),
                ],
              ),
            ),
          ),
          Center(
            child: FadeTransition(
              opacity: t,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 28,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/logo.png',
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            const ColoredBox(
                          color: Color(0xFF3E4C6E),
                          child: Icon(
                            Icons.headset_rounded,
                            size: 44,
                            color: Color(0xFFF4F5F9),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 26),
                  const Text(
                    '静听',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFF4F5F9),
                      letterSpacing: 3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '专注收听，安然如初',
                    style: TextStyle(
                      fontSize: 12.5,
                      letterSpacing: 1.0,
                      color: const Color(0xFFF4F5F9).withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 44),
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: const Color(0xFFF4F5F9).withValues(alpha: 0.85),
                      backgroundColor:
                          const Color(0xFFF4F5F9).withValues(alpha: 0.16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
