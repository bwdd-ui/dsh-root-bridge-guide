#!/usr/bin/env bash
# DSH Go Root 桥 · 环境自检
# 用法: bash check-env.sh
# 需要: adb 已连接设备（adb devices 能看到 device），且设备已 root（su 可用）
set -u

PKG="${PKG:-io.github.ccch1mneyyy.dsh_app}"
MOD="/data/adb/modules/dsh_root_bridge"
ROOTCTL="${HOME:-/root}/rootctl"

c() { printf '\033[%sm%s\033[0m' "$1" "$2"; }
ok()   { echo "  $(c '1;32' '✅') $*"; }
bad()  { echo "  $(c '1;31' '❌') $*"; }
warn() { echo "  $(c '1;33' '⚠️ ') $*"; }
hdr()  { printf '\n\033[1;36m== %s ==\033[0m\n' "$*"; }

FAIL=0

hdr "1. adb 设备连接"
if adb devices 2>/dev/null | grep -qw device; then
  ok "$(adb devices | awk 'NR>1 && $2=="device"{print $1}' | paste -sd, -)"
else
  bad "没有状态为 device 的设备。先 adb connect / 开无线调试"; FAIL=1
fi

hdr "2. root 身份（adb shell su -c id）"
RID="$(adb shell 'su -c id' 2>/dev/null | tr -d '\r')"
case "$RID" in
  *"uid=0(root)"*) ok "$RID" ;;
  "")              bad "su 执行失败或返回空（可能未授权/未开传统 SU 命令支持）"; FAIL=1 ;;
  *)               bad "不是 root：$RID"; FAIL=1 ;;
esac

hdr "3. 模块文件（应为 8 个）"
FILES="$(adb shell "su -c 'ls $MOD 2>/dev/null'" 2>/dev/null | tr -d '\r')"
N=$(printf '%s\n' "$FILES" | grep -c . || true)
echo "$FILES" | sed 's/^/    /'
if [ "${N:-0}" -ge 8 ]; then ok "共 $N 个文件"
else bad "只有 $N 个文件 —— 大概率是 Hybrid Mount 只复制了 3 个。运行 fix-module-files.sh 补齐"; FAIL=1; fi
for f in service.sh dsh-root.sh; do
  echo "$FILES" | grep -qx "$f" && ok "存在 $f" || { bad "缺少 $f"; FAIL=1; }
done

hdr "4. 心跳（~/rootctl/status/alive）"
if [ -f "$ROOTCTL/status/alive" ]; then
  V=$(cat "$ROOTCTL/status/alive" 2>/dev/null); NOW=$(date +%s)
  AGE=$(( NOW - ${V:-0} ))
  if [ "$AGE" -le 180 ]; then ok "心跳 ${AGE}s 前"; else bad "心跳过期 ${AGE}s（守护可能已退出）"; FAIL=1; fi
else
  bad "没有心跳文件（模块守护没启动，或没打开过 DSH Go 建目录）"; FAIL=1
fi

hdr "5. 正式验证 root 桥"
OUT="$(printf 'id\ngetenforce' | bash "$ROOTCTL/root-run.sh" 2>&1)"
echo "$OUT" | sed 's/^/    /'
if echo "$OUT" | grep -q 'uid=0(root)' && echo "$OUT" | grep -qiE 'Enforcing|Permissive'; then
  ok "root 桥可用"
else
  bad "root 桥不可用"; FAIL=1
fi

hdr "结果"
if [ "$FAIL" -eq 0 ]; then
  echo "  $(c '1;32' '全部通过 ✅')  root 桥已就绪。"
else
  echo "  $(c '1;31' '存在问题 ❌')  见上面对应项，或看 docs/06-故障排查.md"
fi
exit "$FAIL"
