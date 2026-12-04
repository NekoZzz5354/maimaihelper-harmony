# MaimaiHelper Plus · HarmonyOS NEXT (HAP)

2.3.0R 起，HarmonyOS NEXT 不再走 APK：APK 里的「鸿蒙兼容层适配」已全部移除，
鸿蒙用户改用本目录的 HAP 工程。两端共用同一个服务端接口，配置项一一对应。

**自 1.1.0H 起本工程单独立项**：版本号独立于 Android（Android `2.3.x` / 鸿蒙 `1.x.xH`），
不再跟着 APK 的数字走，功能节奏也各自排期。

```
GET {服务端地址}?token={密钥}   → 二维码图片（PNG/JPEG）
GET https://mai.chongxi.us/api/bot → 服务器状态 JSON
```

## 一、功能对照

| 能力 | Android（2.3.3） | HarmonyOS（1.2.1H-Fix2） |
| --- | --- | --- |
| 取码 | HttpURLConnection 拉图 + Bitmap | `@kit.NetworkKit` 拉字节 → base64 交给 `Image` |
| 本地识别 | ZXing（打包在 APK 内） | Scan Kit `detectBarcode.decode`（图片落缓存目录识别后立刻删），系统能力，不联网 |
| 定时获取 | Handler + AlarmManager + 前台服务 | `setInterval`，页面隐藏时停表 |
| 有效期 | 到期隐藏 + 向服务端补一次丢弃请求 | 同上 |
| 深色 | 截屏幕布 + 圆形揭幕（2.3.1） | 系统 `setColorMode` + 系统栏图标反色 |
| 沉浸式 | `edge-to-edge` + 状态栏透明 | 窗口铺满 + `getWindowAvoidArea` 动态避让（1.1.0H 修复） |
| 底部导航 | M3 胶囊指示 / Miuix 标签栏 | 官方 `Tabs` + 悬浮页签 `barFloatingStyle`：沉浸材质 + `TabBarSymbol` 系统符号 |
| 服务器状态 | 原生渲染 | 原生渲染 |
| 语言 | 三语（values / values-en / values-zh-rTW） | 三语（base / en_US / zh_TW） |
| 后台保活 | 前台服务 + Shizuku | 不做：HarmonyOS 后台模型不同，长驻后台需申请长时任务，本工程未申请 |

## 二、已经构建好的 HAP

`maimaihelper-harmony-1.2.1H-Fix2.hap` 是 **DevEco 工具链真编出来的包**，不是占位文件：

```
ets/modules.abc        138,324 B   ArkTS 编译产物（页面 + 三个视图 + EntryAbility 全在里面）
resources.index         13,255 B   资源索引（三语字符串、深浅色、图标）
module.json              1,655 B   包名 vip.cdms.maimaihelper / 1.2.1H-Fix2 / versionCode 1020102
+ 签名块（v1 块级签名，hap-sign-tool verify-app 通过）
```

构建环境：**DevEco Studio 26.0.0.865**，自带 SDK API 26（`26.0.0.105`）+
hvigor + 内置 Node 24，Windows 命令行即可，不需要打开图形界面。
旧版（API 12 基线）用的是 HarmonyOS 命令行工具 5.0.3（SDK 5.0.0(12) + Node 18）。

### 这个签名能装到哪

| 签名方式 | 能装到 | 说明 |
| --- | --- | --- |
| 本包（自签 Root CA → Sub CA → App） | OpenHarmony 设备、DevEco 模拟器、开了开发者模式且信任自签证书的设备 | 证书链完整、profile 未过期，`hdc install` 可过；零售 HarmonyOS 机会在安装器校验证书链时拒绝 |
| 华为 AGC 自动签名 | 任意 HarmonyOS NEXT 零售机 | 证书与 **设备 UDID 绑定**，必须用你的华为账号在 DevEco 里生成，别人代签无效 |

零售机装不上不是包坏了，是信任链问题——华为只认自家 AGC 签发的应用证书。
拿到自己的 `.p12` + `.p7b` 后，把 `sign_local.sh` 里的证书参数替换掉重签即可（见第四节）。

安装：

```bash
hdc list targets                 # 确认设备已连上
hdc install maimaihelper-harmony-1.2.1H-Fix2.hap
hdc shell aa start -a EntryAbility -b vip.cdms.maimaihelper
```

## 三、自己重新构建

### A. Linux / macOS（命令行，本仓库验证过的方式）

```bash
export HOS_TOOLS=/opt/hos/tools/command-line-tools   # 解压命令行工具的根目录
./build_hap.sh                                        # 编译 + 自签，产物在上一级目录
```

`build_hap.sh` 做三件事：设好 `NODE_HOME` / `DEVECO_SDK_HOME` → 跑 `hvigorw assembleHap`
→ 调 `sign_local.sh` 自签。想只出 unsigned 包：`SKIP_SIGN=1 ./build_hap.sh`；
想要 debug 包（带 sourceMaps、可断点）：`BUILD_MODE=debug ./build_hap.sh`。

### B. Windows + DevEco Studio（本机已用 26.0 验证）

两条路都行：

**B1. 一条命令（编译 + 自签 + 发布，不需要华为账号）**

```bash
./build_hap_win.sh          # Git Bash 里跑
# 产物 ../maimaihelper-harmony-<版本>.hap，并自动上传到 WebDAV harmony/latest 与 harmony/archive/<版本>/
SKIP_PUBLISH=1 ./build_hap_win.sh     # 只出包，不发布
PUBLISH_NOTE="改了什么" ./build_hap_win.sh   # 发布说明写进索引
```

`build_hap_win.sh` 找 DevEco 安装目录里的 `node.exe` 与 `hvigorw.js`，设好
`DEVECO_SDK_HOME`，跑 `assembleHap`，调 `sign_local.sh` 自签，最后按鸿蒙平台调用
`../maimaihelper-project/release.sh` 完成归档、刷新 latest、重写索引与回读校验。
DevEco 装在别处就 `DEVECO_HOME=<安装目录> ./build_hap_win.sh`。

`build_hap.bat` 也是转发到它（双击即可，前提是装了 Git for Windows）。

**B2. IDE 里点（要装零售机时走这条）**

1. `File → Open` 选择本目录，等 Sync 完成；
2. `File → Project Structure → Signing Configs` → 勾选 `Automatically generate signature`
   → 登录华为账号 → `Apply`（这一步会往 `build-profile.json5` 写入你的 AGC 证书）；
3. `Build → Build Hap(s)`。

产物：`entry/build/default/outputs/default/entry-default-signed.hap`。

### C. 手动签名（已装好 SDK、只想换证书）

```bash
java -jar $SDK_LIB/hap-sign-tool.jar sign-app \
  -mode localSign -keyAlias "<你的别名>" -keyPwd <密钥密码> -signAlg SHA256withECDSA \
  -appCertFile <应用证书链.pem> -profileFile <profile.p7b> \
  -inFile entry-default-unsigned.hap -outFile signed.hap \
  -keystoreFile <你的.p12> -keystorePwd <keystore密码>
```

`sign_local.sh` 就是这套流程的自动化版本，包括现场生成 CA、签发应用/Profile 证书、
按 `bundle-name` 生成 profile、签名后 `verify-app` 自检。

## 四、版本与 SDK

| 项 | 值 | 说明 |
| --- | --- | --- |
| bundleName | `vip.cdms.maimaihelper` | 与 APK 同包名，两套生态互不冲突 |
| versionName | `1.2.1H-Fix2` | 鸿蒙独立版本线（`H` 后缀标识 HAP 通道），与 APK 解耦 |
| versionCode | `1020102` | 编码为 1-02-01-02（主-次-修订-构建），与 Android 的 41 互不相干 |
| compileSdk / compatible | `26.0.0` | HarmonyOS API 26；沉浸光感需要它 |
| deviceTypes | phone / tablet / 2in1 | 手机、平板、PC |

**关于最低版本**：本版用了 `@ohos.arkui.uiMaterial`（沉浸光感），这个模块 API 26 才有，
旧系统上没有，所以 `compatibleSdkVersion` 从 `5.0.0(12)` 提到了 `26.0.0`。
HarmonyOS 5.x 设备装不上本版，请用 1.2.0H（API 12 基线）。

注意写法：`compatibleSdkVersion` 是**纯版本号**（`26.0.0`），写成 `26.0.0(26)` 会被 hvigor
判为 `api version parameter is illegal`。

## 五、目录结构

```
maimaihelper-harmony/
├── AppScope/
│   ├── app.json5                     包名、版本、图标
│   └── resources/base/media/app_icon.png
├── entry/
│   ├── build-profile.json5
│   ├── hvigorfile.ts
│   └── src/main/
│       ├── module.json5              入口 Ability、INTERNET 权限
│       ├── ets/
│       │   ├── entryability/EntryAbility.ets   启动时读配置 + setColorMode
│       │   ├── common/
│       │   │   ├── Config.ets        默认地址、上限、版本号
│       │   │   ├── Store.ets         preferences 持久化（含范围收敛）
│       │   │   ├── Net.ets           取图 / 取 JSON / base64 / PixelMap
│       │   │   ├── Qr.ets            Core Vision Kit 本地识别
│       │   │   ├── Status.ets        状态接口解析
│       │   │   ├── Theme.ets         深浅色（系统 setColorMode）
│       │   │   ├── Material.ets      沉浸光感材质（ImmersiveMaterial 三档 + 兜底）
│       │   │   └── Util.ets          时间格式、URL 校验
│       │   ├── pages/Index.ets       状态机 + 定时器 + 三个页签
│       │   └── views/
│       │       ├── HomeView.ets      二维码卡片、双倒计时、解析结果
│       │       ├── StatusView.ets    服务器状态
│       │       └── SettingsView.ets  服务端、取码参数、外观、语言
│       └── resources/
│           ├── base/element/{string,color}.json
│           ├── dark/element/color.json      深色配色
│           ├── en_US/element/string.json
│           └── zh_TW/element/string.json
├── hvigor/hvigor-config.json5
├── build-profile.json5
├── hvigorfile.ts
├── oh-package.json5
├── build_hap.bat                     Windows 双击入口（转发到 build_hap_win.sh）
├── build_hap_win.sh                  Windows 一站式构建 + 自签（用 DevEco 自带 hvigor）
├── build_hap.sh                      Linux/macOS 一站式构建 + 自签（command-line-tools）
└── sign_local.sh                     本地 CA 签名脚本（可换成 AGC 证书）
```

## 六、行为细节

- **首启不自动取码**：和 Android 版一致，必须用户点一次「获取二维码」，避免后台偷偷续票据。
- **到期即隐藏**：`ttl` 秒后清空图片，并向服务端补一次请求但不接收（作废旧票据）。
- **识别不上传**：Scan Kit 是系统能力，图片只落在应用缓存目录（识别完 `unlink`），票据不出设备。
- **主题**：`setColorMode` 由系统合成过渡，深浅切换本身就是系统动画；
  资源目录 `dark/element/color.json` 覆盖同名颜色，无需重启。切换时同步把
  状态栏/导航条图标颜色反转（`syncSystemBars`），深色下不会出现黑图标压在黑底上。
- **沉浸式**：`setWindowLayoutFullScreen(true)` 让窗口铺满，页面再用
  `getWindowAvoidArea` 拿到的 `topRect` / `bottomRect` 做内边距；
  `avoidAreaChange` 回调里重算，旋转、折叠、手势/三键导航切换都不会错位。
  系统栏本身设成 `#00000000`，视觉上内容一直延伸到屏幕边缘。
- **底部 Tab**：1.2.0H 起改用 ArkUI 官方组件，不再自绘滑块：
  `Tabs` + `TabContent` + `BottomTabBarStyle`，选中态与图标着色由系统负责；
  图标用 `TabBarSymbol` 包 `SymbolGlyphModifier($r('sys.symbol.house_fill'))` 等系统符号；
  `scrollable(false)` 让纵向滑动留给页面列表。
- **沉浸光感**：材质只做在**底部页签栏**（`barFloatingStyle` + `uiMaterial.ImmersiveMaterial`，
  两侧 12vp、离底 6vp）。官方对 `systemMaterial` 的生效范围有限制：除弹窗类 / Slider / Toggle /
  Select 外，其余组件只在 `Navigation`/`NavDestination` 标题栏与 `BarPosition.End` 的底部
  TabBar 生效，卡片和按钮上设了不会显示，所以那些位置保持纯色。
  **必须同时满足**：`barPosition = BarPosition.End`、`barOverlap(true)`（否则没有可透的背景）、
  以及不要再叠 `barBackgroundBlurStyle`（会盖住材料层）。设置页可开关、可调材质厚度；
  设备不支持或应用级 `disable` 时退回 `barBackgroundBlurStyle` 全宽毛玻璃。
- **动效**：取码状态切换用 `animateTo` 做卡片缩放淡入（260ms）；
  页签切换内容淡入 + 上移 12vp（220ms）；倒计时用 `NumericTextTransition` 数字翻牌
  （只认正整数，前导 0 用静态文本占位，超过一小时退回普通字符串）；
  中心二维码图标是 `SymbolGlyph($r('sys.symbol.qrcode'))` + `AppearSymbolEffect`。
- **语言**：`i18n.System.setAppPreferredLanguage` 生效后部分界面需重启应用才刷新
  （系统限制），下次启动必定生效。

## 七、已知限制

- 未做后台长时任务：应用被划掉后不再自动取码。HarmonyOS NEXT 需要申请
  `ohos.permission.KEEP_BACKGROUND_RUNNING` 并声明长时任务类型，属于另一套审核范围，本版未纳入。
- 未做桌面卡片（Form）与快捷开关，HarmonyOS 的 ArkTS 卡片是独立进程模型，需单独开发。
- HarmonyOS 5.0 以下（含 4.x 的 Android 兼容层）请继续用 APK；本工程仅面向 HarmonyOS NEXT。
- **最低 API 26**：沉浸光感依赖 `@ohos.arkui.uiMaterial`；5.x 设备请用 1.2.0H（API 12 基线）。
