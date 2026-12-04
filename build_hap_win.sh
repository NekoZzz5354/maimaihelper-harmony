#!/usr/bin/env bash
# Windows 构建入口：用 DevEco Studio 自带的 node + hvigor 编译，再用本地证书自签。
#
# 与 build_hap.sh 的区别：那个走的是 command-line-tools（Linux/macOS），
# 这个直接用 DevEco 安装目录里的一套，Windows 上装完 IDE 就能构建。
#
# 用法：
#   ./build_hap_win.sh                     构建 + 自签 + 发布到 WebDAV
#   SKIP_PUBLISH=1 ./build_hap_win.sh      只构建自签，不发布
#   PUBLISH_NOTE="改了什么" ./build_hap_win.sh   发布时带的说明（写进索引）
# 可用环境变量：
#   DEVECO_HOME  DevEco Studio 安装目录，默认 C:\Program Files\Huawei\DevEco Studio
#   BUILD_MODE   debug | release，默认 release
#   SKIP_SIGN    设为 1 只构建不签名
#   HAP_SUFFIX   产物名后缀（如 -api26），用于同一版本号并存多份不同基线的构建；带后缀时不自动发布
set -euo pipefail
cd "$(dirname "$0")"

DEVECO_HOME="${DEVECO_HOME:-C:\\Program Files\\Huawei\\DevEco Studio}"
# 允许传 Windows 形式（C:\...）或 Git Bash 形式（/c/...）
case "$DEVECO_HOME" in
  /*) DEVECO_U="$DEVECO_HOME" ;;
  *) DEVECO_U="$(cygpath -u "$DEVECO_HOME")" ;;
esac

NODE="$DEVECO_U/tools/node/node.exe"
HVIGOR="$DEVECO_U/tools/hvigor/bin/hvigorw.js"

if [ ! -x "$NODE" ] || [ ! -f "$HVIGOR" ]; then
  echo "找不到 DevEco Studio 的 node / hvigor：$DEVECO_U" >&2
  echo "装好 DevEco Studio 26 后，或用 DEVECO_HOME=<安装目录> 指定" >&2
  exit 1
fi
if [ ! -d "$DEVECO_U/sdk/default/openharmony" ]; then
  echo "DevEco SDK 不完整：$DEVECO_U/sdk/default/openharmony" >&2
  echo "在 IDE 的 SDK Manager 里装 HarmonyOS SDK 26 后重试" >&2
  exit 1
fi

export DEVECO_SDK_HOME="$DEVECO_U/sdk"

VNAME="$(grep -oE '"versionName"[[:space:]]*:[[:space:]]*"[^"]+"' AppScope/app.json5 \
  | head -1 | sed -E 's/.*"([^"]+)"$/\1/')"

echo "== hvigor assembleHap（$VNAME，${BUILD_MODE:-release}）=="
"$NODE" "$HVIGOR" \
  --mode module -p product=default -p buildMode="${BUILD_MODE:-release}" \
  -p module=entry@default assembleHap --no-daemon

UNSIGNED="entry/build/default/outputs/default/entry-default-unsigned.hap"
if [ ! -f "$UNSIGNED" ]; then
  echo "构建完成但没找到产物：$UNSIGNED" >&2
  exit 1
fi

# HAP_SUFFIX 用于「版本号不变但基线不同」的场景（例如同一版本号的 API 12 与 API 26 两份构建），
# 避免后一次构建直接覆盖前一份。留空即沿用 <版本>.hap。
OUT="../maimaihelper-harmony-${VNAME}${HAP_SUFFIX:-}.hap"

if [ "${SKIP_SIGN:-0}" = "1" ]; then
  echo "已跳过签名：$UNSIGNED"
  exit 0
fi

# sign_local.sh 里调的是 java，用迁移环境里的 JDK；系统已装 JDK 也可以直接用
if ! command -v java >/dev/null 2>&1; then
  if [ -x /c/MH/env/jdk21/bin/java.exe ]; then
    export PATH="/c/MH/env/jdk21/bin:$PATH"
  else
    echo "找不到 java，签名需要 JDK 17+" >&2
    exit 1
  fi
fi

echo "== 自签 =="
./sign_local.sh "$UNSIGNED" "$OUT"

echo "产物：$OUT"

# ---------- 发布到 WebDAV ----------
# 约定：构建完就发。发布逻辑全部在 maimaihelper-project/release.sh 里（唯一实现，
# 负责归档、刷新 latest、重写三份索引、回读校验），这里只负责按鸿蒙平台调用它。
if [ "${SKIP_PUBLISH:-0}" = "1" ]; then
  echo "已跳过发布（SKIP_PUBLISH=1）"
  exit 0
fi

# 带后缀的产物是「并存版本」，不该顶掉线上的同名发布
if [ -n "${HAP_SUFFIX:-}" ]; then
  echo "已指定 HAP_SUFFIX=${HAP_SUFFIX}（并存构建），跳过自动发布"
  exit 0
fi

RELEASE_SH="../maimaihelper-project/release.sh"
if [ ! -f "$RELEASE_SH" ]; then
  echo "找不到发布脚本：$RELEASE_SH，跳过发布" >&2
  exit 0
fi

echo "== 发布到 WebDAV =="
(
  cd ../maimaihelper-project
  PLATFORM=harmony ./release.sh none "${PUBLISH_NOTE:-构建发布 $VNAME}"
)
