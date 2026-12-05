#!/bin/bash
# ============================================================
# 恢复密钥材料（.env + mTLS 证书 + Cloudflare 隧道凭据）
#
# 用法:
#   bash restore-secrets.sh <secrets.enc>            预览（不写盘）
#   bash restore-secrets.sh <secrets.enc> --apply    真正写入
#   bash restore-secrets.sh <secrets.enc> --apply --pass-file /path/to/.secrets.pass
# ============================================================
set -uo pipefail

FILE="${1:-}"
MODE="preview"
PASS_FILE="/srv/incudal-backups/.secrets.pass"

shift || true
while [ $# -gt 0 ]; do
  case "$1" in
    --apply) MODE="apply" ;;
    --pass-file) PASS_FILE="${2:-}"; shift ;;
    *) echo "未知参数: $1"; exit 1 ;;
  esac
  shift
done

[ -f "$FILE" ] || { echo "用法: bash $0 <secrets.enc> [--apply] [--pass-file PATH]"; exit 1; }
[ -f "$PASS_FILE" ] || { echo "✗ 找不到口令文件 $PASS_FILE（用 --pass-file 指定）"; exit 1; }

TMPD=$(mktemp -d); trap 'rm -rf "$TMPD"' EXIT

openssl enc -d -aes-256-cbc -pbkdf2 -in "$FILE" -out "$TMPD/secrets.tgz" -pass file:"$PASS_FILE" 2>/dev/null \
  || { echo "✗ 解密失败：口令不对或文件损坏"; exit 1; }

tar xzf "$TMPD/secrets.tgz" -C "$TMPD" 2>/dev/null || { echo "✗ 解压失败"; exit 1; }

echo "包内容："
find "$TMPD" -maxdepth 3 -type f ! -name secrets.tgz | sed "s|$TMPD|  |"

if [ "$MODE" = "preview" ]; then
  echo
  echo "预览模式，未写盘。确认无误后加 --apply 执行。"
  exit 0
fi

echo
echo "写入……"
[ -f "$TMPD/.env" ] && install -m 600 "$TMPD/.env" /opt/incudal/.env && echo "  ✓ /opt/incudal/.env"
[ -f "$TMPD/client.crt" ] && install -m 644 "$TMPD/client.crt" /opt/incudal/server/certs/client.crt && echo "  ✓ server/certs/client.crt"
[ -f "$TMPD/client.key" ] && install -m 600 "$TMPD/client.key" /opt/incudal/server/certs/client.key && echo "  ✓ server/certs/client.key"

if [ -d "$TMPD/etc/cloudflared" ]; then
  mkdir -p /etc/cloudflared /root/cf-ppua/.cloudflared
  for f in "$TMPD"/etc/cloudflared/*.yml; do
    [ -f "$f" ] && install -m 644 "$f" "/etc/cloudflared/$(basename "$f")" && echo "  ✓ /etc/cloudflared/$(basename "$f")"
  done
  for f in "$TMPD"/etc/cloudflared/*.json; do
    [ -f "$f" ] && install -m 600 "$f" "/root/cf-ppua/.cloudflared/$(basename "$f")" && echo "  ✓ /root/cf-ppua/.cloudflared/$(basename "$f")"
  done
  [ -f "$TMPD/etc/cloudflared/cert.pem" ] && install -m 600 "$TMPD/etc/cloudflared/cert.pem" /root/cf-ppua/.cloudflared/cert.pem && echo "  ✓ /root/cf-ppua/.cloudflared/cert.pem"
fi

chown -R 1001:65533 /opt/incudal/server/certs 2>/dev/null || true

echo
echo "完成。接着执行："
echo "  cd /opt/incudal && docker compose up -d --force-recreate app"
echo "  systemctl restart cloudflared cloudflared-incudal"
echo
echo "注意：若 .env 里的 ENCRYPTION_KEY 与当前库不匹配，库里加密字段（agent 密钥 / Turnstile / bot token）仍需重新填写。"
