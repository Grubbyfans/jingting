import 'package:flutter/foundation.dart';

/// 主框架 Tab 切换总线：0 = 收听，1 = 书架，2 = 发现，3 = 我的
class HomeTabs {
  HomeTabs._();

  static final ValueNotifier<int> index = ValueNotifier<int>(0);

  /// 重复点击当前 Tab 时递增，供各页监听并平滑滚回顶部
  static final ValueNotifier<int> reselectTick = ValueNotifier<int>(0);

  static void switchTo(int i) {
    if (index.value == i) {
      reselectTick.value++;
      return;
    }
    index.value = i;
  }
}
