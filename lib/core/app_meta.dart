/// 应用元信息（版本号与 pubspec.yaml 保持一致）
///
/// ⚠️ 每次发版必须和 pubspec.yaml 的 version 一起改，否则「检查更新」会误判：
/// 这里是拿本地版本去和 GitHub Release 的 tag 比大小。
class AppMeta {
  AppMeta._();

  static const String name = '静听';
  static const String version = '0.1.0';

  /// 副标题 / 一句话介绍
  static const String tagline = '免登录、无广告、专注收听的 B 站有声小说播放器';

  /// 开源仓库（上游项目，MIT 协议要求保留版权与出处）
  ///
  /// 静听自己的仓库建立后再替换；在此之前不提供任何版本下载入口，
  /// 避免用户误装上游原版应用。
  static const String repoUrl = 'https://github.com/fengqiao57/abts';

  /// 开源协议
  static const String licenseUrl = '$repoUrl/blob/main/LICENSE';

  /// 问题反馈
  static const String issuesUrl = '$repoUrl/issues';
}