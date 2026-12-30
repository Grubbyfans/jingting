<div align="center">

<img src="docs/logo.png" width="120" alt="静听" />

# 静听

**专注收听有声小说的 Android 播放器**

Flutter · Android · 永久免费

</div>

---

## 1. 项目介绍

「静听」是在开源项目 [阿B听书（ABTS）](https://github.com/fengqiao57/abts) 基础上继续开发的独立 Android 应用：把 B 站作为有声书库，搜索、分类浏览有声小说、评书、相声、广播剧，点开即听。

- 原项目：阿B听书（ABTS），作者 fengqiao57，MIT 协议；
- 本项目：静听，沿用原项目的播放、离线缓存、后台播放等能力，仅做品牌化、独立包名与独立发布签名的调整；
- 原项目的版权与许可信息保留在 [LICENSE](LICENSE) 中，二次开发同样遵循 MIT 协议。

「静听」与哔哩哔哩无任何官方关联或背书；内容来自哔哩哔哩公开视频的音频轨道，应用本身不存储、不修改、不二次分发任何内容。

### 1.1 应用标识

| 配置 | 正式版 | 测试版 |
| --- | --- | --- |
| 应用名称 | 静听 | 静听测试版 |
| 英文名称 | JingTing | JingTing Test |
| applicationId | `com.yuezhou.jingting` | `com.yuezhou.jingting.test` |
| versionName | `0.1.0` | `0.1.0` |
| versionCode | `4` | `4` |
| 签名 | 静听专用 Release 签名 | 同一套 Release 签名 |

正式版与测试版使用不同的 applicationId，可以同时安装，应用数据互不干扰。

## 2. 开发环境

本项目当前使用的工具链版本：

| 组件 | 版本 / 要求 |
| --- | --- |
| Flutter | 3.44.9（stable，Dart 3.12.2） |
| Dart SDK | `^3.10.8`（见 `pubspec.yaml`） |
| JDK | **17**（Gradle 8.14 对更高版本 JDK 兼容性有限） |
| Gradle | 8.14（`android/gradle/wrapper`，发行包走腾讯云镜像） |
| Android Gradle Plugin | 8.11.1 |
| Kotlin | 2.2.20 |
| Android SDK Platform | 36（compileSdk / targetSdk = 36，minSdk = 24） |
| Android Build-Tools | 35.0.0 及以上（含 apksigner / aapt2） |
| Node.js | **18+**（仅用于签名的加解密与校验，使用内置 crypto，无第三方依赖） |

### 2.1 macOS 准备

1. 安装 Flutter stable（3.44.x），并加入 `PATH`；
2. 安装 JDK 17，并设置 `JAVA_HOME`（`/usr/libexec/java_home -V` 可查看已安装版本）；
3. 安装 Android Studio / Android SDK，保证 `platforms/android-36` 与 `build-tools` 已安装；
4. 安装 Node.js 18+；
5. 运行 `flutter doctor -v`，确认 Android toolchain 为可用状态。

### 2.2 Windows 准备

1. 安装 Flutter stable、JDK 17、Android SDK 与 Node.js 18+；
2. 签名与构建脚本是 bash 脚本，请在 **Git Bash**（Git for Windows 自带）或 **WSL** 中执行；
3. 设置环境变量 `JAVA_HOME`、`ANDROID_HOME`（或 `ANDROID_SDK_ROOT`），并把 Flutter 的 `bin` 目录加入 `PATH`；
4. 在 Git Bash / WSL 中执行 `flutter doctor -v` 验证环境。

### 2.3 工具链路径约定

脚本不写死任何电脑的绝对路径，按以下方式定位工具链：

| 环境变量 | 作用 | 缺省行为 |
| --- | --- | --- |
| `FLUTTER_BIN` | Flutter 可执行文件 | 回退 `FLUTTER_HOME/bin/flutter`，再回退 `PATH` 中的 `flutter` |
| `FLUTTER_HOME` | Flutter SDK 根目录 | 同上 |
| `JAVA_HOME` | JDK 17 根目录 | 回退 `PATH` 中的 `java` / `keytool` |
| `ANDROID_HOME` / `ANDROID_SDK_ROOT` | Android SDK 根目录 | 回退读取 `android/local.properties` 的 `sdk.dir` |
| `SKIP_PUB_GET=1` | 跳过 `flutter pub get` | 默认每次构建前执行 |

> `android/local.properties` 是各机器自动生成的文件，已被 Git 忽略，不要提交。

## 3. 首次配置 Android 签名

克隆仓库后，**只需要执行一次**：

```bash
git clone git@github.com:Grubbyfans/jingdu.git
cd jingdu
./scripts/setup-signing.sh
```

脚本行为：

1. 检查 Node.js、keytool（JDK）等运行环境；
2. 如果本地已有解密后的签名，直接校验并复用，不会覆盖、不会重新生成；
3. 如果项目内有加密签名文件（`android/signing/release-signing.enc`），提示输入一次解密密码并恢复到 `android/signing/local/`；
4. 如果两者都不存在（全新项目），提示**由你亲自设置解密密码**（输入两次确认，至少 8 位），生成 4096 位 RSA 的 Release Keystore，加密后再回读校验。

安全约定：

- 解密密码不会上传 Git、不会写入源码或配置文件、不会出现在构建日志；
- 本地明文 Keystore 与 `signing.properties` 位于 `android/signing/local/`，已被 `.gitignore` 忽略；
- Git 中保存的只有加密后的 `release-signing.enc` 与非敏感的 `signing-metadata.json`；
- **请务必记住解密密码，并且不要重新生成签名密钥**：丢失密码将无法解密签名材料，重新生成会导致已安装的静听无法覆盖升级。

初始化成功后会输出证书 SHA-256 指纹，该指纹同时记录在 `android/signing/signing-metadata.json` 中，后续每次构建都会自动比对。

## 4. 构建正式版 APK

```bash
./scripts/build-android.sh release
```

- 产物：`dist/jingting-v0.1.0-release.apk`
- 包名：`com.yuezhou.jingting`
- 使用静听专用 Release 签名
- **打包前先按第 7.1 节对比本次内容与上次打包内容，有修改必须递增版本号**

## 5. 构建测试版 APK

```bash
./scripts/build-android.sh test
```

- 产物：`dist/jingting-v0.1.0-test-release.apk`
- 包名：`com.yuezhou.jingting.test`
- 与正式版共用同一套 Release 签名，可与正式版同时安装

构建脚本会自动完成：签名初始化状态检查 → 本地 Keystore 指纹与记录比对 → `flutter pub get` → `flutter build apk --release --flavor ...` → `apksigner` 校验证书指纹 → 输出 APK 路径、包名、版本号与证书 SHA-256。

若签名未初始化，构建会直接失败并提示先运行 `./scripts/setup-signing.sh`，**不会回退到 Android Debug 证书**。

## 6. 换电脑开发

1. `git clone git@github.com:Grubbyfans/jingdu.git`；
2. 安装 Flutter、JDK 17、Android SDK、Node.js（见第 2 节）；
3. 执行一次 `./scripts/setup-signing.sh`，输入**此前设置的解密密码**；
4. 之后直接构建：`./scripts/build-android.sh release` 或 `./scripts/build-android.sh test`。

整个过程不依赖原电脑的任何隐藏配置或绝对路径；只要解密密码正确，解密出的 Keystore 与证书指纹与原电脑完全一致。

## 7. 签名与覆盖安装说明

- 正式版与测试版包名不同，可以共存，数据互不干扰；
- 同一包名的升级必须使用**同一签名证书**，否则安装时报 `INSTALL_FAILED_UPDATE_INCOMPATIBLE`；
- 新 APK 的 `versionCode` 必须大于等于已安装版本，降级安装会报 `INSTALL_FAILED_VERSION_DOWNGRADE`；
- 换电脑不会改变签名：签名材料来自 Git 中的加密文件，密码正确即可恢复同一证书；
- 解密密码丢失且没有其他备份时，将无法再用原证书签名，只能更换包名或卸载重装；
- Git 中保存的是加密签名材料，不是明文私钥；
- 原版「阿B听书」（`dev.pages.abts`）与「静听」包名不同，不存在覆盖关系，可同时安装。

版本号在 `pubspec.yaml` 的 `version:` 字段维护（格式 `versionName+versionCode`），`lib/core/app_meta.dart` 中的 `AppMeta.version` 需与之保持一致。

### 7.1 版本号递增规范

**打包前必须将本次打包内容与上一次打包内容做对比：有修改就必须递增版本号，无修改才可沿用。**

- **有修改 → 必须递增 `versionCode`**：把 `pubspec.yaml` 中 `version:` 的 `+` 后数字加 1（如 `0.1.0+3` → `0.1.0+4`）；若包含新功能、修复或对外可见变更，同时按语义化版本调整 `versionName`，并同步更新 `lib/core/app_meta.dart` 的 `AppMeta.version` 与第 1.1 节的版本信息。
- **无修改 → 可沿用上次版本号**：仅重新构建（如清理缓存、换机器复现构建）且打包内容与上次完全一致时，不递增版本号，沿用 `dist/` 中最近一次 APK 的版本号。

判断「是否有修改」的方法：

1. 以上一次打包对应的 Git 提交为基准（建议每次打包后记录该提交或打 tag，如 `v0.1.0+3`），对比本次打包的实际内容：

   ```bash
   git diff <上次打包的提交> -- . ':(exclude)build' ':(exclude)dist'
   git status --short   # 工作区有未提交改动时，以工作区实际内容为准
   ```

2. 差异中只要包含会影响 APK 内容的文件（`lib/`、`assets/`、`android/`、`pubspec.yaml`、`pubspec.lock`、`scripts/` 等），即视为「有修改」；
3. 只有 `README.md`、`docs/` 等不影响安装包内容的文档改动时，视为「无修改」，无需递增。

补充约定：

- 正式版与测试版共用 `pubspec.yaml` 的版本号，递增一次对两者同时生效；
- 每次打包后建议在 Git 中记录本次打包对应的提交（或打 tag），作为下一次对比的基准；
- 修改版本号后务必确认 `pubspec.yaml` 与 `AppMeta.version` 一致，否则「检查更新」会误判；
- 递增版本号后重新执行构建脚本即可，产物文件名会自动带上新的 `versionName`。

## 8. Gradle Maven 镜像配置（项目专用）

阿里云 Maven 镜像已迁移到项目内部，**只对静听项目生效**，不再依赖全局 `~/.gradle/init.d/`：

| 文件 | 作用 |
| --- | --- |
| `android/settings.gradle.kts` | `pluginManagement.repositories`：Gradle 插件解析优先走阿里云镜像 |
| `android/build.gradle.kts` | `allprojects.repositories`：工程依赖解析优先走阿里云镜像 |
| `android/gradle/wrapper/gradle-wrapper.properties` | Gradle 发行包走腾讯云镜像 |

配置规则：

- 镜像顺序为 阿里云 google → 阿里云 public → 阿里云 gradle-plugin，其后保留 `google()`、`mavenCentral()`、`gradlePluginPortal()` 作为官方回退来源；
- 不使用 `dependencyResolutionManagement` 的强制模式，避免 Flutter `includeBuild` 子构建出现 `prefer settings repositories` 冲突；
- 无需手动传入任何 Gradle 参数，`flutter build` 会自动读取项目配置；
- 如需临时关闭镜像（例如海外网络），设置环境变量后构建即可：

```bash
JINGTING_DISABLE_ALIYUN_MIRROR=1 ./scripts/build-android.sh release
```

- 全局 `~/.gradle/init.d/aliyun-mirrors.gradle` 已删除，其他 Gradle 项目不受本项目配置影响，本项目也不再受全局脚本影响。

## 9. 常见问题

**签名未初始化**

```text
错误：Release 签名未初始化。请先在项目根目录执行：./scripts/setup-signing.sh
```

按提示执行脚本即可；初始化后无需每次输入密码。

**解密密码错误**

脚本会提示「解密失败：密码错误，或加密文件已被篡改」，连续 3 次失败会退出。请确认密码；若确认密码正确仍失败，检查 `android/signing/release-signing.enc` 是否被改动。

**Keystore 不存在 / 本地签名目录不完整**

删除 `android/signing/local/` 后重新执行 `./scripts/setup-signing.sh`，用原密码解密恢复。不要在已有加密文件的仓库里重新生成 Keystore。

**证书指纹不一致**

说明本地 Keystore 被替换，或项目记录的元数据被修改。构建会立即终止；请删除 `android/signing/local/` 后重新解密，仍不一致则说明加密材料已损坏，需要从 Git 历史恢复。

**找不到 Flutter / JDK / Android SDK**

按第 2.3 节设置 `FLUTTER_HOME`、`JAVA_HOME`、`ANDROID_HOME`；确认 `flutter doctor -v` 中 Android toolchain 正常。

**Gradle 依赖下载失败**

项目已内置阿里云镜像；若仍失败，检查网络与代理，或临时关闭镜像对比：

```bash
JINGTING_DISABLE_ALIYUN_MIRROR=1 flutter build apk --release --flavor prod
```

首次构建需要下载 Gradle 发行包与依赖，耗时较长。若公司网络限制 HTTPS，请配置代理后再构建。

**安装提示签名不一致（INSTALL_FAILED_UPDATE_INCOMPATIBLE）**

已安装的同包名应用来自其他证书，无法覆盖。请先卸载旧包（会清除其数据），或确认使用的是本项目签名构建的 APK。

**安装提示版本降级（INSTALL_FAILED_VERSION_DOWNGRADE）**

新 APK 的 versionCode 低于已安装版本。请提升 `pubspec.yaml` 中的 versionCode 后重新构建。

## 10. 项目结构

```text
android/
├── app/                         # Flutter Android 外壳（namespace 保持 dev.pages.abts）
├── signing/
│   ├── release-signing.enc      # 加密后的 Keystore + 别名 + 口令（提交 Git）
│   ├── signing-metadata.json    # 证书指纹等非敏感元数据（提交 Git）
│   ├── .gitignore               # 忽略 local/ 明文材料
│   └── local/                   # 解密后的明文签名（Git 忽略，setup-signing.sh 生成）
├── settings.gradle.kts          # 项目级插件仓库与阿里云镜像
└── build.gradle.kts             # 项目级依赖仓库与阿里云镜像

scripts/
├── setup-signing.sh             # 首次初始化 / 换电脑恢复签名
├── build-android.sh             # 统一构建入口（release / test）
└── signing/crypto.mjs           # scrypt + AES-256-GCM 加解密工具

lib/
├── core/                        # 网络、存储、主题、应用元信息
├── models/                      # Book / Chapter / AudioTrack / UpUser
├── player/                      # 播放器与系统媒体会话
├── services/                    # 数据层、登录态、音频焦点、外链等
├── pages/                       # 书架 / 发现 / 搜索 / 详情 / 播放 / 我的 …
└── widgets/                     # 通用组件
```

签名的 Gradle 配置只读取 `android/signing/local/signing.properties`，该文件由初始化脚本生成；当它缺失时，Release 构建会直接失败，Debug 构建不受影响。

## 11. 免责声明

1. 本应用为第三方个人开发的播放工具，与哔哩哔哩官方无任何关联，不代表、也不受哔哩哔哩官方授权或认可。
2. 应用内所有音频、封面、文字等内容均来自第三方平台的公开链接，版权归原作者及相关权利人所有。本应用不存储、不修改、不二次分发任何内容。
3. 内容仅供个人学习、研究与试听交流使用，请勿用于任何商业用途；请勿下载、录制或传播相关内容。
4. 请在试听后支持正版：如喜欢某部作品，建议前往官方平台购买、订阅或支持作者。
5. 若权利人认为本应用侵犯其合法权益，请告知开发者，我们将在核实后及时处理。
6. 因使用本应用产生的任何直接或间接后果，由使用者自行承担。

## 12. 开源协议与致谢

本项目基于 [阿B听书（ABTS）](https://github.com/fengqiao57/abts) 二次开发，遵循 [MIT](LICENSE) 协议，原作者版权声明已保留。

参考与借鉴了以下开源项目的思路：PiliPlus、biu、bbplayer、bili-music、BiliPai 等。
