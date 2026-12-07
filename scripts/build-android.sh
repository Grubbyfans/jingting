#!/usr/bin/env bash
#
# 静听 Android 统一构建入口
#
# 用法：
#   ./scripts/build-android.sh release   # 正式版：com.yuezhou.jingting
#   ./scripts/build-android.sh test      # 测试版：com.yuezhou.jingting.test
#
# 说明：
#   - 构建前自动校验本地 Release 签名（指纹必须与 android/signing/signing-metadata.json 一致）；
#   - 签名未初始化时直接失败，并提示执行 ./scripts/setup-signing.sh；
#   - 构建完成后校验 APK 签名证书，并输出 APK 路径、包名、版本号与证书指纹；
#   - 全程不输出任何签名口令。
#
# 可通过环境变量指定工具链位置（不硬编码任何电脑的绝对路径）：
#   FLUTTER_BIN    flutter 可执行文件路径；或 FLUTTER_HOME 指向 Flutter SDK 根目录
#   JAVA_HOME      JDK 17 根目录
#   ANDROID_HOME / ANDROID_SDK_ROOT  Android SDK 根目录（缺省时读取 android/local.properties）
#   SKIP_PUB_GET=1 跳过 flutter pub get

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

info() { printf '%s\n' "$*"; }
warn() { printf '提示：%s\n' "$*" >&2; }
die() {
    printf '错误：%s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'EOF'
用法：./scripts/build-android.sh <release|test>
  release  构建「静听」正式版 Release APK（com.yuezhou.jingting）
  test     构建「静听测试版」Release APK（com.yuezhou.jingting.test）
EOF
}

VARIANT="${1:-}"
case "$VARIANT" in
    release)
        FLAVOR="prod"
        OUT_SUFFIX="release"
        ;;
    test)
        # AGP 不允许 flavor 名称以 test 开头，测试版内部 flavor 名为 beta
        FLAVOR="beta"
        OUT_SUFFIX="test-release"
        ;;
    *)
        usage
        exit 2
        ;;
esac

# ---------- 工具链定位 ----------

FLUTTER_EXEC=""
if [ -n "${FLUTTER_BIN:-}" ] && [ -x "$FLUTTER_BIN" ]; then
    FLUTTER_EXEC="$FLUTTER_BIN"
elif [ -n "${FLUTTER_HOME:-}" ] && [ -x "$FLUTTER_HOME/bin/flutter" ]; then
    FLUTTER_EXEC="$FLUTTER_HOME/bin/flutter"
elif command -v flutter >/dev/null 2>&1; then
    FLUTTER_EXEC="$(command -v flutter)"
elif [ -x "$HOME/development/flutter/bin/flutter" ]; then
    # 常见的用户级安装位置（相对 HOME，不写死具体电脑的绝对路径）
    FLUTTER_EXEC="$HOME/development/flutter/bin/flutter"
elif [ -x "$HOME/flutter/bin/flutter" ]; then
    FLUTTER_EXEC="$HOME/flutter/bin/flutter"
fi
[ -n "$FLUTTER_EXEC" ] || die "未找到 Flutter。请安装 Flutter 3.44+，或设置 FLUTTER_BIN / FLUTTER_HOME。"

java_works() {
    [ -n "${1:-}" ] && [ -x "$1" ] && "$1" -version >/dev/null 2>&1
}

JAVA_EXEC=""
if java_works "${JAVA_HOME:-}/bin/java"; then
    JAVA_EXEC="$JAVA_HOME/bin/java"
elif [ -x /usr/libexec/java_home ]; then
    JDK17_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null || true)"
    if java_works "$JDK17_HOME/bin/java"; then
        JAVA_EXEC="$JDK17_HOME/bin/java"
        export JAVA_HOME="$JDK17_HOME"
    fi
fi
if [ -z "$JAVA_EXEC" ] && java_works "$(command -v java 2>/dev/null || true)"; then
    JAVA_EXEC="$(command -v java)"
fi
if [ -z "$JAVA_EXEC" ]; then
    # Homebrew 安装的 JDK 17（Apple Silicon / Intel 两种前缀）
    for candidate in /opt/homebrew/opt/openjdk@17 /usr/local/opt/openjdk@17; do
        if java_works "$candidate/bin/java"; then
            JAVA_EXEC="$candidate/bin/java"
            export JAVA_HOME="$candidate"
            break
        fi
    done
fi
[ -n "$JAVA_EXEC" ] || die "未找到可用的 JDK 17。请安装 JDK 17 并设置 JAVA_HOME。"

# 让 apksigner 等脚本能找到 java
export PATH="$(dirname "$JAVA_EXEC"):$PATH"

JAVA_MAJOR="$("$JAVA_EXEC" -version 2>&1 | head -n 1 | sed -nE 's/.*version "([0-9]+).*/\1/p')"
case "$JAVA_MAJOR" in
    ''|*[!0-9]*) JAVA_MAJOR="" ;;
esac
if [ -n "$JAVA_MAJOR" ] && [ "$JAVA_MAJOR" -lt 17 ]; then
    die "当前 JDK 版本过低（需要 17 及以上）。"
fi
if [ -n "$JAVA_MAJOR" ] && [ "$JAVA_MAJOR" -ge 25 ]; then
    warn "当前 JDK 为 $JAVA_MAJOR，Gradle 8.14 可能不支持。建议使用 JDK 17（并在 JAVA_HOME 中指定）。"
fi

SDK_DIR="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
if [ -z "$SDK_DIR" ] && [ -f "$ROOT_DIR/android/local.properties" ]; then
    SDK_DIR="$(grep -m1 '^sdk.dir=' "$ROOT_DIR/android/local.properties" | cut -d= -f2- || true)"
fi
if [ -z "$SDK_DIR" ] && [ -d "$HOME/Library/Android/sdk" ]; then
    SDK_DIR="$HOME/Library/Android/sdk"
fi
if [ -z "$SDK_DIR" ] && [ -d "$HOME/Android/Sdk" ]; then
    SDK_DIR="$HOME/Android/Sdk"
fi
[ -n "$SDK_DIR" ] && [ -d "$SDK_DIR" ] || die "未找到 Android SDK。请设置 ANDROID_HOME 或 ANDROID_SDK_ROOT。"

BUILD_TOOLS_NAME="$(ls -1 "$SDK_DIR/build-tools" 2>/dev/null | grep -E '^[0-9]+(\.[0-9]+)*$' | sort -t. -k1,1n -k2,2n -k3,3n | tail -n 1)"
[ -n "$BUILD_TOOLS_NAME" ] || die "Android SDK 中缺少 build-tools，请通过 sdkmanager 安装。"
BUILD_TOOLS_DIR="$SDK_DIR/build-tools/$BUILD_TOOLS_NAME"
APKSIGNER="$BUILD_TOOLS_DIR/apksigner"
[ -x "$APKSIGNER" ] || die "未找到 apksigner：$APKSIGNER"

AAPT2="$BUILD_TOOLS_DIR/aapt2"
[ -x "$AAPT2" ] || die "未找到 aapt2：$AAPT2"

# ---------- 签名状态检查 ----------

SIGNING_PROPS="$ROOT_DIR/android/signing/local/signing.properties"
KEYSTORE="$ROOT_DIR/android/signing/local/jingting-release.jks"
META_FILE="$ROOT_DIR/android/signing/signing-metadata.json"

[ -f "$SIGNING_PROPS" ] && [ -f "$KEYSTORE" ] \
    || die "Release 签名未初始化。请先在项目根目录执行：./scripts/setup-signing.sh"
[ -f "$META_FILE" ] || die "缺少签名元数据：$META_FILE"

command -v node >/dev/null 2>&1 || die "未找到 Node.js（用于校验签名元数据），请安装 Node.js 18+。"

normalize_fp() {
    printf '%s' "$1" | tr -d ' :' | tr '[:lower:]' '[:upper:]'
}

sha256_of_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    else
        openssl dgst -sha256 "$1" | awk '{print $NF}'
    fi
}

EXPECTED_KS_SHA="$(node -e 'process.stdout.write(require(process.argv[1]).keystoreSha256 || "")' "$META_FILE" || true)"
EXPECTED_CERT_SHA="$(node -e 'process.stdout.write(require(process.argv[1]).certificateSha256 || "")' "$META_FILE" || true)"
[ -n "$EXPECTED_KS_SHA" ] && [ -n "$EXPECTED_CERT_SHA" ] || die "签名元数据不完整：$META_FILE"

ACTUAL_KS_SHA="$(sha256_of_file "$KEYSTORE")"
[ "$ACTUAL_KS_SHA" = "$EXPECTED_KS_SHA" ] \
    || die "本地 Keystore 与项目记录不一致（指纹不符），已停止构建。请重新运行 ./scripts/setup-signing.sh 或检查签名文件。"

# ---------- 构建 ----------

cd "$ROOT_DIR"

if [ "${SKIP_PUB_GET:-0}" != "1" ]; then
    info "==> flutter pub get"
    "$FLUTTER_EXEC" pub get
fi

info "==> flutter build apk --release --flavor $FLAVOR"
"$FLUTTER_EXEC" build apk --release --flavor "$FLAVOR"

BUILT_APK="$ROOT_DIR/build/app/outputs/flutter-apk/app-$FLAVOR-release.apk"
if [ ! -f "$BUILT_APK" ]; then
    BUILT_APK="$(find "$ROOT_DIR/build/app/outputs/flutter-apk" -maxdepth 1 -name "*-$FLAVOR-release*.apk" 2>/dev/null | head -n 1)"
fi
[ -n "$BUILT_APK" ] && [ -f "$BUILT_APK" ] || die "构建结束但未找到 APK（预期：app-$FLAVOR-release.apk）。"

VERSION_LINE="$(grep -m1 '^version:' "$ROOT_DIR/pubspec.yaml" | awk '{print $2}')"
VERSION_NAME="${VERSION_LINE%%+*}"

mkdir -p "$ROOT_DIR/dist"
OUTPUT_APK="$ROOT_DIR/dist/jingting-v${VERSION_NAME}-${OUT_SUFFIX}.apk"
cp -f "$BUILT_APK" "$OUTPUT_APK"

# ---------- 签名与包信息校验 ----------

info "==> apksigner verify"
APKSIGNER_OUT="$(mktemp "${TMPDIR:-/tmp}/jingting-apksigner.XXXXXX")"
trap 'rm -f "$APKSIGNER_OUT"' EXIT
if ! "$APKSIGNER" verify --print-certs "$OUTPUT_APK" >"$APKSIGNER_OUT" 2>&1; then
    cat "$APKSIGNER_OUT" >&2 || true
    die "APK 签名校验失败。"
fi
APK_CERT_SHA="$(sed -n 's/.*certificate SHA-256 digest: //p' "$APKSIGNER_OUT" | head -n 1)"
[ -n "$APK_CERT_SHA" ] || die "未能从 apksigner 输出中读取证书 SHA-256。"

[ "$(normalize_fp "$APK_CERT_SHA")" = "$(normalize_fp "$EXPECTED_CERT_SHA")" ] \
    || die "APK 证书指纹与项目记录不一致。APK：$APK_CERT_SHA 记录：$EXPECTED_CERT_SHA"

BADGING="$("$AAPT2" dump badging "$OUTPUT_APK")"
APP_PACKAGE="$(printf '%s\n' "$BADGING" | sed -n "s/^package: name='\([^']*\)'.*/\1/p" | head -n 1)"
APP_VERSION_CODE="$(printf '%s\n' "$BADGING" | sed -n "s/^package: .*versionCode='\([^']*\)'.*/\1/p" | head -n 1)"
APP_VERSION_NAME="$(printf '%s\n' "$BADGING" | sed -n "s/^package: .*versionName='\([^']*\)'.*/\1/p" | head -n 1)"
APP_LABEL="$(printf '%s\n' "$BADGING" | sed -n "s/^application-label:'\([^']*\)'.*/\1/p" | head -n 1)"

# ---------- 输出 ----------

info ""
info "构建完成"
info "  APK          ：$OUTPUT_APK"
info "  应用名称     ：$APP_LABEL"
info "  包名         ：$APP_PACKAGE"
info "  版本         ：$APP_VERSION_NAME（versionCode $APP_VERSION_CODE）"
info "  构建变体     ：$FLAVOR / release"
info "  签名证书 SHA-256：$APK_CERT_SHA"
info "  签名校验     ：通过（非 Android Debug 证书，与项目记录一致）"
