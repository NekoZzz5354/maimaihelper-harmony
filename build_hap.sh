#!/usr/bin/env bash
# 在 Linux / macOS 上无 DevEco 图形界面直接构建 HAP。
#
# 依赖：HarmonyOS 命令行工具（含 SDK 与 hvigor），解压后把根目录传给 HOS_TOOLS，
# 例如：
#   export HOS_TOOLS=/opt/hos/tools/command-line-tools
#   ./build_hap.sh
#
# 产物：entry/build/default/outputs/default/entry-default-unsigned.hap
#       ../maimaihelper-harmony-<版本>.hap（自签，可直接装 HarmonyOS NEXT 设备/模拟器）
set -euo pipefail

cd "$(dirname "$0")"

HOS_TOOLS="${HOS_TOOLS:-/opt/hos/tools/command-line-tools}"
if [ ! -d "$HOS_TOOLS/hvigor" ]; then
  echo "找不到 HarmonyOS 命令行工具：$HOS_TOOLS" >&2
  echo "请解压 commandline-tools-linux-x64-*.zip 后用 HOS_TOOLS=<路径> 指定" >&2
  exit 1
fi

export NODE_HOME="$HOS_TOOLS/tool/node"
export PATH="$NODE_HOME/bin:$PATH"
export DEVECO_SDK_HOME="$HOS_TOOLS/sdk"

echo "== hvigor assembleHap =="
node "$HOS_TOOLS/hvigor/bin/hvigorw.js" \
  --mode module -p product=default -p buildMode="${BUILD_MODE:-release}" \
  -p module=entry@default assembleHap --no-daemon

UNSIGNED="entry/build/default/outputs/default/entry-default-unsigned.hap"
VERSION="$(python3 -c "import json;print(json.load(open('AppScope/app.json5',encoding='utf-8'))['app']['versionName'])" 2>/dev/null || echo unknown)"
OUT="../maimaihelper-harmony-${VERSION}.hap"

if [ "${SKIP_SIGN:-0}" = "1" ]; then
  echo "已跳过签名：$UNSIGNED"
  exit 0
fi

echo "== 自签 =="
./sign_local.sh "$UNSIGNED" "$OUT"
echo "产物：$OUT"
