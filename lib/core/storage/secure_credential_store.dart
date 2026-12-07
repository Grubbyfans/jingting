import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// B 站登录凭证的安全存储。
///
/// 数据由 flutter_secure_storage 用 Android Keystore 保护的数据密钥加密后，
/// 写入应用私有目录（SharedPreferences 文件 `jingting_credentials.xml`），
/// 任何位置都不再出现明文 Cookie。
///
/// 旧版本把 Cookie 明文写在 SharedPreferences 的 `bili_cookie` 键里，
/// 这里只做**删除**，不做迁移：升级后一律按未登录处理，用户重新扫码即可。
class SecureCredentialStore {
  SecureCredentialStore._();
  static final SecureCredentialStore instance = SecureCredentialStore._();

  /// 安全存储命名空间：同时决定数据文件、包装密钥文件与 Keystore 别名。
  /// 修改时必须同步更新 res/xml/backup_rules.xml 与 data_extraction_rules.xml
  /// 中的排除规则，否则凭证会进入系统备份。
  static const storageNamespace = 'jingting_credentials';

  /// 凭证键名（加密后落盘）
  static const _cookieKey = 'bili_cookie';

  /// 旧版本明文 Cookie 的 SharedPreferences 键名（仅用于清理）
  static const _legacyPlaintextKey = 'bili_cookie';

  /// 单次读写上限：Keystore 异常时不能让启动或网络请求无限等待
  static const _timeout = Duration(seconds: 3);

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(storageNamespace: storageNamespace),
  );

  /// 读取失败后本次进程不再重复尝试，避免启动/请求被反复卡住。
  bool _readFailed = false;

  /// 读取加密凭证；失败或数据损坏时返回 null（调用方按未登录处理）。
  Future<String?> readCookie() async {
    if (_readFailed) return null;
    try {
      final value = await _storage.read(key: _cookieKey).timeout(_timeout);
      if (value == null || value.isEmpty) return null;
      return value;
    } catch (e) {
      // 只输出异常类型：异常信息里可能带键名，凭证内容一律不落日志
      _readFailed = true;
      debugPrint('[SecureStore] read failed: ${e.runtimeType}');
      return null;
    }
  }

  /// 写入加密凭证；失败时静默降级（本次运行不持久化，不影响当前会话）。
  Future<void> writeCookie(String cookie) async {
    try {
      await _storage.write(key: _cookieKey, value: cookie).timeout(_timeout);
      _readFailed = false;
    } catch (e) {
      debugPrint('[SecureStore] write failed: ${e.runtimeType}');
    }
  }

  /// 删除加密凭证
  Future<void> clear() async {
    try {
      await _storage.delete(key: _cookieKey).timeout(_timeout);
      _readFailed = false;
    } catch (e) {
      debugPrint('[SecureStore] clear failed: ${e.runtimeType}');
    }
  }

  /// 清除旧版本遗留的明文 Cookie。
  ///
  /// 必须在启动恢复登录态之前调用；退出登录时再调用一次兜底。
  Future<void> purgeLegacyPlaintext() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.containsKey(_legacyPlaintextKey)) {
        await prefs.remove(_legacyPlaintextKey);
        debugPrint('[SecureStore] legacy plaintext cookie removed');
      }
    } catch (e) {
      debugPrint('[SecureStore] purge legacy failed: ${e.runtimeType}');
    }
  }
}
