#!/bin/bash
# 修复本机 Incus 信任：加入当前面板证书，并清掉旧面板遗留的 panel 证书
# 用法: bash fix-incus-trust.sh
set -uo pipefail

CERT=/tmp/incudal-panel.crt
if [ "${1:-}" = "--cert-file" ] && [ -n "${2:-}" ]; then CERT="$2"; fi
if [ ! -f "$CERT" ]; then
  echo "用法: bash $0 [--cert-file /path/to/client.crt]（默认 /tmp/incudal-panel.crt）"; exit 1
fi
[ -f "$CERT" ] || { echo "✗ 证书不存在: $CERT"; exit 1; }
chmod 644 "$CERT"

FP=$(openssl x509 -in "$CERT" -noout -fingerprint -sha256 | sed 's/^.*=//' | tr -d ':' | tr 'A-F' 'a-f')
echo "当前面板证书指纹: $FP"

TMP=$(mktemp); PLAN=$(mktemp)
if ! incus config trust list --format json > "$TMP" 2>/dev/null; then
  echo "✗ 读不到信任列表（incus 命令不可用？）"; rm -f "$TMP" "$PLAN"; exit 1
fi

python3 - "$FP" "$TMP" > "$PLAN" <<'PY'
import json, re, sys
fp = re.sub(r'[^0-9a-f]', '', sys.argv[1].lower())
try:
    data = json.load(open(sys.argv[2]))
except Exception:
    data = []
norm = lambda s: re.sub(r'[^0-9a-f]', '', (s or '').lower())
have = False; olds = []
for e in data:
    n = norm(e.get('fingerprint')); name = e.get('name') or ''
    if n == fp:
        have = True
    elif re.match(r'^(panel|incudal-panel(-[0-9]{8})?)$', name):
        olds.append((e.get('fingerprint'), name))
print('HAVE', 1 if have else 0)
for f, n in olds:
    print('OLD', f, n)
PY
rm -f "$TMP"

HAVE=$(awk '/^HAVE/{print $2}' "$PLAN")
if [ "$HAVE" = "1" ]; then
  echo "· 当前证书已在信任列表"
else
  if incus config trust add-certificate "$CERT" --name incudal-panel >/dev/null 2>&1; then
    echo "✓ 已加入当前证书"
  else
    echo "✗ 加入失败"; rm -f "$PLAN"; exit 1
  fi
fi

COUNT=0
while read -r tag f name; do
  [ "${tag:-}" = "OLD" ] || continue
  if incus config trust delete "$f" >/dev/null 2>&1; then
    echo "✓ 已移除旧证书 ${name} ($f)"; COUNT=$((COUNT+1))
  else
    echo "! 移除失败 ${name} ($f)"
  fi
done < "$PLAN"
rm -f "$PLAN"
[ "$COUNT" = "0" ] && echo "· 没有需要清理的旧证书"

echo "--- 当前信任列表:"
incus config trust list 2>/dev/null | sed 's/^/  /'
echo "--- 验证:"
echo "  本机实例数: $(incus list --format csv 2>/dev/null | wc -l)"
