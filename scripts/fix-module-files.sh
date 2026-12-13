#!/usr/bin/env bash
# DSH Go Root 桥 · 补齐模块缺失文件（针对 Hybrid Mount 只复制 3 个文件的坑）
# 用法: bash fix-module-files.sh [模块zip路径]
#   默认: /sdcard/Download/DSH-Go/dsh-root-bridge-ksu/dsh-root-bridge-1.3.0-ksu.zip
# 需要: adb 已连接设备 + 设备已 root（su 可用）
set -euo pipefail

ZIP="${1:-/sdcard/Download/DSH-Go/dsh-root-bridge-ksu/dsh-root-bridge-1.3.0-ksu.zip}"
MOD="/data/adb/modules/dsh_root_bridge"
TMP="$(dirname "$ZIP")/_mod"

echo "== 模块 zip: $ZIP"
[ -f "$ZIP" ] || { echo "找不到 zip，请把路径作为参数传入"; exit 1; }

echo "== 解压到临时目录: $TMP"
rm -rf "$TMP"; mkdir -p "$TMP"
unzip -o "$ZIP" -d "$TMP" >/dev/null

echo "== 用 root 回填到 $MOD 并设置权限"
adb shell "su -c 'mkdir -p $MOD && cp -a $TMP/. $MOD/ && chmod 755 $MOD/*.sh'"

echo "== 回填后的文件列表（应为 >=8 个）"
adb shell "su -c 'ls -la $MOD/'"

echo
echo "== 校验关键脚本"
for f in service.sh dsh-root.sh; do
  adb shell "su -c 'test -x $MOD/$f'" && echo "  OK  $f 可执行" || echo "  !!  $f 缺失或不可执行"
done

echo
echo "== 若尚未重启，可先手动拉起守护验证："
echo "   adb shell \"su -c '/system/bin/sh $MOD/service.sh'\""
echo "   adb shell \"su -c 'cat /data/adb/dsh_root_bridge.log'\"   # 应出现「守护启动 … 就绪」"
echo "== 长期生效请重启手机，让开机 service.sh 自动拉起。"
