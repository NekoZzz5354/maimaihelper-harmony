#!/usr/bin/env bash
# 用本地自签证书给 HAP 签名（不需要华为账号）。
# 用法：./sign_local.sh <unsigned.hap> <out.hap>
#
# 证书体系：Root CA -> Sub CA -> App/Profile 证书，全部现场生成，
# 适合 OpenHarmony 设备 / 模拟器 / 内部测试包。华为零售机需要 AGC 签名，
# 见 README 里“真机安装”一节。
set -euo pipefail

# 工程根目录：后面会 cd 到签名工作目录，先固定下来
PROJ="$(cd "$(dirname "$0")" && pwd)"

# profile 里的版本号必须和 AppScope/app.json5 一致，否则装不上；
# 这里直接从清单里读，避免手改漏改。
VNAME="$(grep -oE '"versionName"[[:space:]]*:[[:space:]]*"[^"]+"' "$PROJ/AppScope/app.json5" \
  | head -1 | sed -E 's/.*"([^"]+)"$/\1/')"
VCODE="$(grep -oE '"versionCode"[[:space:]]*:[[:space:]]*[0-9]+' "$PROJ/AppScope/app.json5" \
  | head -1 | grep -oE '[0-9]+$')"
BNAME="$(grep -oE '"bundleName"[[:space:]]*:[[:space:]]*"[^"]+"' "$PROJ/AppScope/app.json5" \
  | head -1 | sed -E 's/.*"([^"]+)"$/\1/')"

IN_HAP="${1:?usage: sign_local.sh <unsigned.hap> <out.hap>}"
OUT_HAP="${2:?usage: sign_local.sh <unsigned.hap> <out.hap>}"
# 后面会 cd 到工作目录，先固化成绝对路径，否则相对路径会失效
IN_HAP="$(cd "$(dirname "$IN_HAP")" && pwd)/$(basename "$IN_HAP")"
OUT_HAP="$(cd "$(dirname "$OUT_HAP" 2>/dev/null || echo .)" && pwd)/$(basename "$OUT_HAP")"

SDK_LIB="${DEVECO_SDK_HOME:-/opt/hos/tools/command-line-tools/sdk}/default/openharmony/toolchains/lib"
TOOL="$SDK_LIB/hap-sign-tool.jar"
WORK="$(cd "$(dirname "$IN_HAP")" && pwd)/sign"
mkdir -p "$WORK"
cd "$WORK"

PWD_KS=123456
KS=local.p12
APP_KEY=maimaihelper-app
PROFILE_KEY=maimaihelper-profile
CA_KEY=maimaihelper-root
SUB_KEY=maimaihelper-sub

ROOT_SUBJ="C=CN,O=MaimaiHelper,OU=Dev,CN=MaimaiHelper Root CA"
SUB_SUBJ="C=CN,O=MaimaiHelper,OU=Dev,CN=MaimaiHelper Sub CA"
APP_SUBJ="C=CN,O=MaimaiHelper,OU=Dev,CN=MaimaiHelper App"
PROFILE_SUBJ="C=CN,O=MaimaiHelper,OU=Dev,CN=MaimaiHelper Profile"

run() { java -jar "$TOOL" "$@" 2>&1 | grep -vE "INFO  -" || true; }

if [ ! -f "$KS" ]; then
  echo "== 生成密钥与证书链 =="
  run generate-keypair -keyAlias "$CA_KEY" -keyPwd $PWD_KS -keyAlg ECC -keySize NIST-P-256 \
      -keystoreFile "$KS" -keystorePwd $PWD_KS
  run generate-ca -keyAlias "$CA_KEY" -keyPwd $PWD_KS -keyAlg ECC -keySize NIST-P-256 \
      -subject "$ROOT_SUBJ" -signAlg SHA256withECDSA -validity 3650 \
      -basicConstraintsPathLen 1 -keystoreFile "$KS" -keystorePwd $PWD_KS -outFile root-ca.cer

  run generate-keypair -keyAlias "$SUB_KEY" -keyPwd $PWD_KS -keyAlg ECC -keySize NIST-P-256 \
      -keystoreFile "$KS" -keystorePwd $PWD_KS
  run generate-ca -keyAlias "$SUB_KEY" -keyPwd $PWD_KS -keyAlg ECC -keySize NIST-P-256 \
      -issuer "$ROOT_SUBJ" -issuerKeyAlias "$CA_KEY" -issuerKeyPwd $PWD_KS \
      -subject "$SUB_SUBJ" -signAlg SHA256withECDSA -validity 3650 \
      -keystoreFile "$KS" -keystorePwd $PWD_KS -outFile sub-ca.cer

  run generate-keypair -keyAlias "$APP_KEY" -keyPwd $PWD_KS -keyAlg ECC -keySize NIST-P-256 \
      -keystoreFile "$KS" -keystorePwd $PWD_KS
  run generate-app-cert -keyAlias "$APP_KEY" -keyPwd $PWD_KS \
      -issuer "$SUB_SUBJ" -issuerKeyAlias "$SUB_KEY" -issuerKeyPwd $PWD_KS \
      -subject "$APP_SUBJ" -signAlg SHA256withECDSA -validity 3650 -outForm certChain \
      -rootCaCertFile root-ca.cer -subCaCertFile sub-ca.cer \
      -keystoreFile "$KS" -keystorePwd $PWD_KS -outFile app-chain.cer

  run generate-keypair -keyAlias "$PROFILE_KEY" -keyPwd $PWD_KS -keyAlg ECC -keySize NIST-P-256 \
      -keystoreFile "$KS" -keystorePwd $PWD_KS
  run generate-profile-cert -keyAlias "$PROFILE_KEY" -keyPwd $PWD_KS \
      -issuer "$SUB_SUBJ" -issuerKeyAlias "$SUB_KEY" -issuerKeyPwd $PWD_KS \
      -subject "$PROFILE_SUBJ" -signAlg SHA256withECDSA -validity 3650 -outForm certChain \
      -rootCaCertFile root-ca.cer -subCaCertFile sub-ca.cer \
      -keystoreFile "$KS" -keystorePwd $PWD_KS -outFile profile-chain.cer
fi

echo "== 生成 profile（$VNAME / $VCODE）=="
python3 - "$PWD" "$SDK_LIB/UnsgnedReleasedProfileTemplate.json" "$VNAME" "$VCODE" "$BNAME" <<'PY'
import json, re, sys, time
work = sys.argv[1]
tpl_path = sys.argv[2]
vname = sys.argv[3]
vcode = int(sys.argv[4])
bname = sys.argv[5]
tpl = json.load(open(tpl_path, encoding='utf-8'))

chain = open(work + '/app-chain.cer', encoding='utf-8').read().replace('\r\n', '\n')
leaf = re.findall(r'-----BEGIN CERTIFICATE-----.*?-----END CERTIFICATE-----', chain, re.S)[0]
now = int(time.time())
tpl['version-name'] = vname
tpl['version-code'] = vcode
tpl['bundle-info']['bundle-name'] = bname
tpl['bundle-info']['distribution-certificate'] = leaf + '\n'
tpl['validity'] = {'not-before': now - 86400, 'not-after': now + 3650 * 86400}
tpl['uuid'] = '9d2f7c31-4a44-4c1b-9f0e-2b7a15c8d610'
json.dump(tpl, open(work + '/profile.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=2)
print('bundle-name =', tpl['bundle-info']['bundle-name'])
PY

run sign-profile -mode localSign -keyAlias "$PROFILE_KEY" -keyPwd $PWD_KS \
    -signAlg SHA256withECDSA -profileCertFile profile-chain.cer \
    -inFile profile.json -keystoreFile "$KS" -keystorePwd $PWD_KS -outFile profile.p7b

echo "== 签名 HAP =="
run sign-app -mode localSign -keyAlias "$APP_KEY" -keyPwd $PWD_KS \
    -signAlg SHA256withECDSA -appCertFile app-chain.cer -profileFile profile.p7b \
    -inFile "$IN_HAP" -keystoreFile "$KS" -keystorePwd $PWD_KS -outFile "$OUT_HAP"

echo "== 校验 =="
run verify-app -inFile "$OUT_HAP" -outCertChain "$WORK/verify-chain.cer" -outProfile "$WORK/verify-profile.p7b"
ls -la "$OUT_HAP"
