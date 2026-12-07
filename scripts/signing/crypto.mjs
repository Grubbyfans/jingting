#!/usr/bin/env node
/**
 * 静听 Android 签名材料加解密工具
 *
 * 设计要点：
 * - 仅使用 Node.js 内置 crypto 模块（底层为 OpenSSL），不引入任何第三方依赖；
 * - 密钥派生：scrypt（内存硬 KDF，参数记录在 signing-metadata.json）；
 * - 加密算法：AES-256-GCM 认证加密，任何篡改或错误密码都会解密失败；
 * - 随机 salt / nonce 每次生成，随密文一起存放在容器头部，并作为 GCM AAD 的一部分；
 * - 密码只从标准输入读取，不进入命令行参数、不写入环境变量、不落盘到明文文件之外。
 *
 * 子命令：
 *   random-password                     输出 32 字节随机密码（hex），用于 Keystore 口令
 *   encrypt  --keystore ...             加密 Keystore 与口令，生成 .enc 与 metadata
 *   decrypt  --in ... --out-dir ...     解密到本地目录，生成 Keystore 与 signing.properties
 */

import {
  createCipheriv,
  createDecipheriv,
  createHash,
  randomBytes,
  scryptSync,
} from 'node:crypto';
import {
  chmodSync,
  mkdirSync,
  readFileSync,
  writeFileSync,
} from 'node:fs';
import { dirname, join } from 'node:path';

const MAGIC = Buffer.from('JTSG', 'ascii');
const CONTAINER_VERSION = 1;
const SALT_BYTES = 32;
const NONCE_BYTES = 12;
const TAG_BYTES = 16;
const KEY_BYTES = 32;
const SCRYPT_PARAMS = { N: 32768, r: 8, p: 1 };
// scrypt 内存需求约为 128 * N * r 字节（约 32 MB），需要显式放开上限
const SCRYPT_MAX_MEM = 256 * 1024 * 1024;
const AAD = Buffer.from('jingting-signing-container-v1', 'ascii');
const PAYLOAD_FORMAT = 'jingting-signing-payload-v1';

function fail(message) {
  console.error(`错误：${message}`);
  process.exit(1);
}

function parseArgs(argv) {
  const args = { _: [] };
  for (let i = 0; i < argv.length; i += 1) {
    const token = argv[i];
    if (token.startsWith('--')) {
      const key = token.slice(2);
      const next = argv[i + 1];
      if (next !== undefined && !next.startsWith('--')) {
        args[key] = next;
        i += 1;
      } else {
        args[key] = true;
      }
    } else {
      args._.push(token);
    }
  }
  return args;
}

function requireArg(args, key) {
  const value = args[key];
  if (typeof value !== 'string' || value.length === 0) {
    fail(`缺少参数 --${key}`);
  }
  return value;
}

/** 从 stdin 读取密码（脚本通过管道注入，不进入 argv / 环境变量） */
function readPasswordFromStdin() {
  let raw = '';
  try {
    raw = readFileSync(0, 'utf8');
  } catch {
    fail('无法从标准输入读取密码');
  }
  const password = raw.split('\n')[0].replace(/\r$/, '');
  if (password.length === 0) {
    fail('密码为空');
  }
  return password;
}

function sha256Hex(buffer) {
  return createHash('sha256').update(buffer).digest('hex');
}

function deriveKey(password, salt) {
  return scryptSync(password, salt, KEY_BYTES, {
    N: SCRYPT_PARAMS.N,
    r: SCRYPT_PARAMS.r,
    p: SCRYPT_PARAMS.p,
    maxmem: SCRYPT_MAX_MEM,
  });
}

function encryptContainer(payload, password) {
  const salt = randomBytes(SALT_BYTES);
  const nonce = randomBytes(NONCE_BYTES);
  const header = Buffer.concat([
    MAGIC,
    Buffer.from([CONTAINER_VERSION, SALT_BYTES]),
    salt,
    nonce,
  ]);
  const key = deriveKey(password, salt);
  const cipher = createCipheriv('aes-256-gcm', key, nonce);
  cipher.setAAD(header);
  const ciphertext = Buffer.concat([
    cipher.update(Buffer.from(JSON.stringify(payload), 'utf8')),
    cipher.final(),
  ]);
  const tag = cipher.getAuthTag();
  return Buffer.concat([header, ciphertext, tag]);
}

function decryptContainer(container, password) {
  const headerLen = 4 + 2 + SALT_BYTES + NONCE_BYTES;
  if (container.length <= headerLen + TAG_BYTES) {
    fail('加密文件不完整或已损坏');
  }
  if (!container.subarray(0, 4).equals(MAGIC)) {
    fail('不是静听签名加密文件（文件标识不匹配）');
  }
  if (container[4] !== CONTAINER_VERSION) {
    fail(`不支持的加密容器版本：${container[4]}`);
  }
  if (container[5] !== SALT_BYTES) {
    fail('加密文件已损坏：salt 长度异常');
  }
  const salt = container.subarray(6, 6 + SALT_BYTES);
  const nonce = container.subarray(6 + SALT_BYTES, headerLen);
  const header = container.subarray(0, headerLen);
  const tag = container.subarray(container.length - TAG_BYTES);
  const ciphertext = container.subarray(headerLen, container.length - TAG_BYTES);

  const key = deriveKey(password, salt);
  const decipher = createDecipheriv('aes-256-gcm', key, nonce);
  decipher.setAAD(header);
  decipher.setAuthTag(tag);

  let plaintext;
  try {
    plaintext = Buffer.concat([decipher.update(ciphertext), decipher.final()]);
  } catch {
    fail('解密失败：密码错误，或加密文件已被篡改');
  }

  let payload;
  try {
    payload = JSON.parse(plaintext.toString('utf8'));
  } catch {
    fail('解密后的内容格式异常');
  }
  if (payload.format !== PAYLOAD_FORMAT) {
    fail('解密内容格式不受支持');
  }
  for (const field of ['keystoreFilename', 'keyAlias', 'storePassword', 'keyPassword', 'keystoreBase64']) {
    if (typeof payload[field] !== 'string' || payload[field].length === 0) {
      fail(`解密内容缺少字段：${field}`);
    }
  }
  return payload;
}

function commandRandomPassword() {
  // 32 字节随机数 → 64 位十六进制，避免口令中出现 shell / properties 特殊字符
  process.stdout.write(randomBytes(32).toString('hex'));
}

function commandEncrypt(args) {
  const keystorePath = requireArg(args, 'keystore');
  const alias = requireArg(args, 'alias');
  const keystoreName = requireArg(args, 'keystore-name');
  const storePasswordFile = requireArg(args, 'store-password-file');
  const keyPasswordFile = requireArg(args, 'key-password-file');
  const outPath = requireArg(args, 'out');
  const metaPath = requireArg(args, 'meta');
  const certSha256 = requireArg(args, 'cert-sha256');
  const certSubject = requireArg(args, 'cert-subject');
  const validityDays = requireArg(args, 'validity-days');

  const password = readPasswordFromStdin();
  const keystoreBytes = readFileSync(keystorePath);
  if (keystoreBytes.length === 0) {
    fail('Keystore 文件为空');
  }
  const storePassword = readFileSync(storePasswordFile, 'utf8').trim();
  const keyPassword = readFileSync(keyPasswordFile, 'utf8').trim();

  const payload = {
    format: PAYLOAD_FORMAT,
    keystoreFilename: keystoreName,
    keyAlias: alias,
    storePassword,
    keyPassword,
    keystoreBase64: keystoreBytes.toString('base64'),
  };

  const container = encryptContainer(payload, password);
  mkdirSync(dirname(outPath), { recursive: true });
  writeFileSync(outPath, container, { mode: 0o644 });

  const metadata = {
    formatVersion: 1,
    app: '静听（JingTing）',
    keystoreFilename: keystoreName,
    keystoreSha256: sha256Hex(keystoreBytes),
    certificateSha256: certSha256.toUpperCase(),
    certificateSubject: certSubject,
    certificateValidityDays: Number(validityDays),
    encryption: {
      cipher: 'AES-256-GCM',
      kdf: 'scrypt',
      scrypt: {
        N: SCRYPT_PARAMS.N,
        r: SCRYPT_PARAMS.r,
        p: SCRYPT_PARAMS.p,
        keyLength: KEY_BYTES,
      },
      saltBytes: SALT_BYTES,
      nonceBytes: NONCE_BYTES,
      tagBytes: TAG_BYTES,
      aad: AAD.toString('utf8'),
    },
    createdAt: new Date().toISOString(),
    note: '仅包含非敏感信息；密钥别名、Keystore 口令与 Keystore 本体均在 release-signing.enc 中加密保存。',
  };
  writeFileSync(metaPath, `${JSON.stringify(metadata, null, 2)}\n`, { mode: 0o644 });

  process.stdout.write(`keystoreSha256=${metadata.keystoreSha256}\n`);
  process.stdout.write(`certificateSha256=${metadata.certificateSha256}\n`);
}

function commandDecrypt(args) {
  const inPath = requireArg(args, 'in');
  const outDir = requireArg(args, 'out-dir');
  const password = readPasswordFromStdin();

  const container = readFileSync(inPath);
  const payload = decryptContainer(container, password);
  const keystoreBytes = Buffer.from(payload.keystoreBase64, 'base64');

  mkdirSync(outDir, { recursive: true, mode: 0o700 });
  try {
    chmodSync(outDir, 0o700);
  } catch {
    // Windows 忽略权限位，无需处理
  }

  const keystorePath = join(outDir, payload.keystoreFilename);
  const propsPath = join(outDir, 'signing.properties');
  writeFileSync(keystorePath, keystoreBytes, { mode: 0o600 });
  const props = [
    '# 由 scripts/setup-signing.sh 自动生成，请勿提交到 Git',
    `storeFile=${payload.keystoreFilename}`,
    `storePassword=${payload.storePassword}`,
    `keyAlias=${payload.keyAlias}`,
    `keyPassword=${payload.keyPassword}`,
    '',
  ].join('\n');
  writeFileSync(propsPath, props, { mode: 0o600 });
  try {
    chmodSync(keystorePath, 0o600);
    chmodSync(propsPath, 0o600);
  } catch {
    // Windows 忽略权限位，无需处理
  }

  process.stdout.write(`keystoreSha256=${sha256Hex(keystoreBytes)}\n`);
  process.stdout.write(`keyAlias=${payload.keyAlias}\n`);
  process.stdout.write(`keystorePath=${keystorePath}\n`);
}

function main() {
  const [, , command, ...rest] = process.argv;
  const args = parseArgs(rest);
  switch (command) {
    case 'random-password':
      commandRandomPassword();
      break;
    case 'encrypt':
      commandEncrypt(args);
      break;
    case 'decrypt':
      commandDecrypt(args);
      break;
    default:
      fail('用法：crypto.mjs <random-password|encrypt|decrypt> [选项]');
  }
}

main();
