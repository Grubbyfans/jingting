#!/usr/bin/env bash
#
# 静听 Android Release 签名初始化脚本
#
# 用途：
#   1. 首次运行：生成项目专用 Release Keystore，要求用户亲自设置解密密码，
#      随后把 Keystore、别名与口令一起加密保存到 android/signing/release-signing.enc；
#   2. 已加密文件、但本机还没有解密结果时：输入一次解密密码，恢复本地签名文件；
#   3. 本地签名已就绪时：直接提示成功，不会重复解密、不会重新生成 Keystore。
#
# 安全约定：
#   - 解密密码只通过标准输入传给 Node 进程，不写入命令行参数、环境变量或磁盘；
#   - 明文 Keystore 与 signing.properties 只写入 android/signing/local/（已被 .gitignore 忽略）；
#   - 输出中不包含任何口令；任何步骤失败都会以非零状态退出，绝不静默生成新密钥。

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SIGNING_DIR="$ROOT_DIR/android/signing"
ENV_FILE="$SIGNING_DIR/release-signing.enc"
META_FILE="$SIGNING_DIR/signing-metadata.json"
LOCAL_DIR="$SIGNING_DIR/local"
PROPS_FILE="$LOCAL_DIR/signing.properties"
CRYPTO="$SCRIPT_DIR/signing/crypto.mjs"

KEYSTORE_NAME="jingting-release.jks"
KEY_ALIAS="jingting"
KEY_VALIDITY_DAYS="36500"
CERT_SUBJECT="CN=JingTing, OU=JingTing, O=JingTing, L=Shanghai, ST=Shanghai, C=CN"

info() { printf '%s\n' "$*"; }
warn() { printf '提示：%s\n' "$*" >&2; }
die() {
    printf '错误：%s\n' "$*" >&2
    exit 1
}

# ---------- 运行环境检查 ----------

command -v node >/dev/null 2>&1 || die "未找到 Node.js。签名加解密依赖 Node.js 18+（仅使用内置 crypto 模块），请先安装后重试。"
NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
[ "$NODE_MAJOR" -ge 18 ] 2>/dev/null || die "Node.js 版本过低（当前 $(node --version)），请安装 18 或更高版本。"

keytool_works() {
    [ -n "${1:-}" ] && [ -x "$1" ] && "$1" -help >/dev/null 2>&1
}

KEYTOOL_BIN=""
if keytool_works "${JAVA_HOME:-}/bin/keytool"; then
    KEYTOOL_BIN="$JAVA_HOME/bin/keytool"
elif [ -x /usr/libexec/java_home ]; then
    # macOS 自带工具，可定位已安装的 JDK 17
    JDK17_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null || true)"
    if keytool_works "$JDK17_HOME/bin/keytool"; then
        KEYTOOL_BIN="$JDK17_HOME/bin/keytool"
    fi
fi
if [ -z "$KEYTOOL_BIN" ] && keytool_works "$(command -v keytool 2>/dev/null || true)"; then
    KEYTOOL_BIN="$(command -v keytool)"
fi
if [ -z "$KEYTOOL_BIN" ]; then
    # Homebrew 安装的 JDK 17（Apple Silicon / Intel 两种前缀）
    for candidate in /opt/homebrew/opt/openjdk@17 /usr/local/opt/openjdk@17; do
        if keytool_works "$candidate/bin/keytool"; then
            KEYTOOL_BIN="$candidate/bin/keytool"
            break
        fi
    done
fi
[ -n "$KEYTOOL_BIN" ] || die "未找到可用的 keytool。请安装 JDK 17 并设置 JAVA_HOME。"

sha256_of_file() {
    if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "$1" | awk '{print $1}'
    elif command -v shasum >/dev/null 2>&1; then
        shasum -a 256 "$1" | awk '{print $1}'
    elif command -v openssl >/dev/null 2>&1; then
        openssl dgst -sha256 "$1" | awk '{print $NF}'
    else
        die "系统缺少 sha256 计算工具（sha256sum / shasum / openssl）"
    fi
}

meta_value() {
    node -e '
        const fs = require("fs");
        const meta = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
        const value = meta[process.argv[2]];
        if (value === undefined || value === null) process.exit(2);
        process.stdout.write(String(value));
    ' "$META_FILE" "$1"
}

normalize_fp() {
    printf '%s' "$1" | tr -d ' :' | tr '[:lower:]' '[:upper:]'
}

# ---------- 口令读取（不回显、不进 history） ----------

prompt_secret() {
    local prompt="$1"
    local value=""
    printf '%s' "$prompt" >&2
    IFS= read -r -s value || {
        printf '\n' >&2
        return 1
    }
    printf '\n' >&2
    printf '%s' "$value"
}

# ---------- 校验 ----------

CERT_SHA256=""

verify_keystore() {
    local keystore="$1"
    local props="$2"

    local store_pass alias fp expected_ks expected_fp actual_ks
    store_pass="$(grep -m1 '^storePassword=' "$props" | cut -d= -f2- || true)"
    alias="$(grep -m1 '^keyAlias=' "$props" | cut -d= -f2- || true)"
    [ -n "$store_pass" ] || die "签名配置缺少 storePassword"
    [ -n "$alias" ] || die "签名配置缺少 keyAlias"

    [ -f "$keystore" ] || die "Keystore 文件不存在：$keystore"
    [ -f "$META_FILE" ] || die "缺少签名元数据：$META_FILE"

    expected_ks="$(meta_value keystoreSha256)" || die "签名元数据缺少 keystoreSha256"
    actual_ks="$(sha256_of_file "$keystore")"
    [ "$actual_ks" = "$expected_ks" ] || die "Keystore 文件与项目记录不一致（可能被替换或损坏）。已停止，请勿继续构建。"

    fp="$(LC_ALL=C KS_STORE_PASS="$store_pass" "$KEYTOOL_BIN" -list -v \
        -keystore "$keystore" -alias "$alias" -storepass:env KS_STORE_PASS 2>/dev/null \
        | awk -F'SHA256: ' '/SHA256:/{print $2; exit}' || true)"
    [ -n "$fp" ] || die "无法读取证书指纹：Key Alias 不存在或 Keystore 口令错误。"

    expected_fp="$(meta_value certificateSha256)" || die "签名元数据缺少 certificateSha256"
    [ "$(normalize_fp "$fp")" = "$(normalize_fp "$expected_fp")" ] \
        || die "证书指纹与项目记录不一致，已停止构建。本地：$fp 记录：$expected_fp"

    CERT_SHA256="$fp"
}

install_local_signing() {
    local src_dir="$1"
    mkdir -p "$LOCAL_DIR"
    chmod 700 "$LOCAL_DIR" 2>/dev/null || true
    mv "$src_dir/$KEYSTORE_NAME" "$LOCAL_DIR/$KEYSTORE_NAME"
    mv "$src_dir/signing.properties" "$PROPS_FILE"
    chmod 600 "$LOCAL_DIR/$KEYSTORE_NAME" "$PROPS_FILE" 2>/dev/null || true
}

print_summary() {
    info ""
    info "Android Release 签名已就绪："
    info "  Keystore ：$LOCAL_DIR/$KEYSTORE_NAME"
    info "  配置     ：$PROPS_FILE"
    info "  Key Alias：$KEY_ALIAS"
    info "  证书 SHA-256：$CERT_SHA256"
    info ""
    info "后续构建无需再次输入密码："
    info "  ./scripts/build-android.sh release"
    info "  ./scripts/build-android.sh test"
}

# ---------- 1. 本地已解密：直接复用 ----------

if [ -f "$PROPS_FILE" ] || [ -f "$LOCAL_DIR/$KEYSTORE_NAME" ]; then
    if [ ! -f "$PROPS_FILE" ] || [ ! -f "$LOCAL_DIR/$KEYSTORE_NAME" ]; then
        die "本地签名目录不完整（$LOCAL_DIR）。请确认无误后删除该目录，再重新运行本脚本。"
    fi
    verify_keystore "$LOCAL_DIR/$KEYSTORE_NAME" "$PROPS_FILE"
    info "签名已初始化，直接复用本地签名（本次未解密、未重新生成 Keystore）。"
    print_summary
    exit 0
fi

[ -t 0 ] || die "需要在真实终端中交互输入密码，请在 Terminal / iTerm 里直接运行本脚本。"

TMP_DIR="$(mktemp -d "${TMPDIR:-/tmp}/jingting-signing.XXXXXX")"
cleanup() { rm -rf "$TMP_DIR"; }
trap cleanup EXIT INT TERM

# ---------- 2. 已有加密文件：解密恢复 ----------

if [ -f "$ENV_FILE" ]; then
    [ -f "$META_FILE" ] || die "缺少签名元数据：$META_FILE（无法校验签名指纹）"
    info "检测到项目内加密签名文件，需要输入一次解密密码。"
    info "（密码不会显示、不会写入文件或 shell 历史）"

    attempts=0
    while [ "$attempts" -lt 3 ]; do
        password="$(prompt_secret "请输入解密密码：")" || die "读取密码失败"
        [ -n "$password" ] || die "密码不能为空"

        if decrypt_output="$(printf '%s' "$password" | node "$CRYPTO" decrypt \
            --in "$ENV_FILE" --out-dir "$TMP_DIR/decrypted" 2>"$TMP_DIR/decrypt.err")"; then
            break
        fi
        cat "$TMP_DIR/decrypt.err" >&2 || true
        attempts=$((attempts + 1))
        if [ "$attempts" -ge 3 ]; then
            die "连续 3 次解密失败，已退出。请确认密码，或检查加密文件是否被篡改。"
        fi
        warn "解密失败，请重试。"
    done

    verify_keystore "$TMP_DIR/decrypted/$KEYSTORE_NAME" "$TMP_DIR/decrypted/signing.properties"
    install_local_signing "$TMP_DIR/decrypted"
    info "签名恢复成功（未生成新 Keystore）。"
    print_summary
    exit 0
fi

# ---------- 3. 全新初始化：生成 Keystore ----------

warn "未找到加密签名文件，将创建全新的「静听」Release Keystore。"
warn "该 Keystore 只应生成一次；此后再重新生成会导致已发布 APK 无法覆盖升级。"
info ""

while :; do
    password="$(prompt_secret "请设置签名解密密码（至少 8 位，输入不回显）：")" || die "读取密码失败"
    if [ "${#password}" -lt 8 ]; then
        warn "密码至少需要 8 位，请重新输入。"
        continue
    fi
    confirm="$(prompt_secret "请再次输入确认：")" || die "读取密码失败"
    if [ "$password" != "$confirm" ]; then
        warn "两次输入不一致，请重新输入。"
        continue
    fi
    break
done

info "正在生成 4096 位 RSA Release 密钥（有效期 ${KEY_VALIDITY_DAYS} 天）..."

keytool_log="$TMP_DIR/keytool.log"
keystore_tmp="$TMP_DIR/$KEYSTORE_NAME"
store_password="$(node "$CRYPTO" random-password)"
printf '%s' "$store_password" >"$TMP_DIR/store.pass"
printf '%s' "$store_password" >"$TMP_DIR/key.pass"
chmod 600 "$TMP_DIR/store.pass" "$TMP_DIR/key.pass"

if ! KS_STORE_PASS="$store_password" "$KEYTOOL_BIN" -genkeypair -v \
    -keystore "$keystore_tmp" -storetype PKCS12 -alias "$KEY_ALIAS" \
    -keyalg RSA -keysize 4096 -validity "$KEY_VALIDITY_DAYS" \
    -dname "$CERT_SUBJECT" \
    -storepass:env KS_STORE_PASS -keypass:env KS_STORE_PASS >"$keytool_log" 2>&1; then
    cat "$keytool_log" >&2 || true
    die "生成 Keystore 失败。请确认 JDK 版本（建议 17）后重试。"
fi

cert_fp="$(LC_ALL=C KS_STORE_PASS="$store_password" "$KEYTOOL_BIN" -list -v \
    -keystore "$keystore_tmp" -alias "$KEY_ALIAS" -storepass:env KS_STORE_PASS 2>/dev/null \
    | awk -F'SHA256: ' '/SHA256:/{print $2; exit}' || true)"
[ -n "$cert_fp" ] || die "无法读取新生成证书的 SHA-256 指纹。"

info "正在加密 Keystore、别名与口令..."
if ! printf '%s' "$password" | node "$CRYPTO" encrypt \
    --keystore "$keystore_tmp" \
    --alias "$KEY_ALIAS" \
    --keystore-name "$KEYSTORE_NAME" \
    --store-password-file "$TMP_DIR/store.pass" \
    --key-password-file "$TMP_DIR/key.pass" \
    --out "$ENV_FILE" \
    --meta "$META_FILE" \
    --cert-sha256 "$cert_fp" \
    --cert-subject "$CERT_SUBJECT" \
    --validity-days "$KEY_VALIDITY_DAYS" >/dev/null; then
    die "加密签名材料失败（已写入的文件可删除后重试）。"
fi

info "正在回读校验加密文件..."
if ! printf '%s' "$password" | node "$CRYPTO" decrypt \
    --in "$ENV_FILE" --out-dir "$TMP_DIR/verify" >/dev/null; then
    die "加密文件回读失败，签名未初始化。"
fi
[ "$(sha256_of_file "$TMP_DIR/verify/$KEYSTORE_NAME")" = "$(sha256_of_file "$keystore_tmp")" ] \
    || die "回读校验失败：解密结果与原始 Keystore 不一致。"

verify_keystore "$TMP_DIR/verify/$KEYSTORE_NAME" "$TMP_DIR/verify/signing.properties"
install_local_signing "$TMP_DIR/verify"

info "签名初始化完成，并已将证书指纹写入 $META_FILE"
print_summary
