# 文件说明

本仓库共 **51 个文件**（含本说明）。下表按目录分组，逐项说明每个文件的作用、关键内容与修改时需要注意的地方。

- 版本基准：`1.2.1H-Fix2`（versionCode `1020102`）
- 构建产物（`.hvigor/`、`entry/build/`、`*.hap`）不入库，见文末「被忽略的目录」

---

## 一、应用级配置 `AppScope/`

应用身份与全局资源。改包名或版本号只能动这里。

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `app.json5` | 应用清单：包名、版本、图标、应用名 | `bundleName = vip.cdms.maimaihelper`；`versionName = 1.2.1H-Fix2`、`versionCode = 1020102`。**构建脚本从这里读版本号**，用来命名 HAP 和归档目录，改版本只改这两行 |
| `resources/base/element/string.json` | 应用级字符串，仅 1 条 | `app_name`，桌面显示的应用名 |
| `resources/base/media/app_icon.png` | 应用图标源文件 | 69,360 字节，供 AGC / 打包工具读取 |

---

## 二、构建配置（根目录 + `hvigor/`）

决定「用什么 SDK 编、编出什么、怎么签」。日常开发基本不用改。

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `build-profile.json5` | 构建总配置 | `compatibleSdkVersion = 26.0.0`（沉浸光感 `@ohos.arkui.uiMaterial` 是 API 26 才引入，降到 12 会直接编不过）；`runtimeOS = HarmonyOS`；product `default`；buildMode `debug` / `release`；模块清单 `entry`。`signingConfigs` 为空数组——签名由脚本现场生成，不写死证书 |
| `oh-package.json5` | 工程级包描述 | `name = maimaihelper`；`dependencies` 为空，**不依赖任何三方库** |
| `hvigorfile.ts` | 根构建脚本 | 导出 `appTasks`，即 hvigor 的应用级任务集 |
| `hvigor/hvigor-config.json5` | hvigor 版本与行为配置 | `modelVersion = 5.0.0`；`dependencies` / `execution` / `logging` 均为默认值 |
| `entry/build-profile.json5` | entry 模块构建配置 | `apiType = stageMode`；`release` 下 `obfuscation.enable = false`，但仍指向规则文件 |
| `entry/oh-package.json5` | entry 模块包描述 | `name = entry`，无三方依赖 |
| `entry/hvigorfile.ts` | 模块构建脚本 | 导出 `hapTasks`，即 HAP 打包任务 |
| `entry/obfuscation-rules.txt` | 混淆规则 | 内容为 `-enable-property-obfuscation`、`-enable-toplevel-obfuscation`，但**当前未启用**：接口字段直接映射服务端 JSON，混淆后线上问题难排查 |

---

## 三、模块声明与入口 `entry/src/main/`

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `module.json5` | 模块声明 | 模块名 `entry`；入口 Ability `EntryAbility`（`./ets/entryability/EntryAbility.ets`）；`deviceTypes`；申请 `ohos.permission.INTERNET`；挂载 `ohos.net.network_security_config`（允许明文 HTTP，自建服务端多为内网地址）；`ohos.arkui.UIMaterial.state`（沉浸光感所需）；图标用分层图标 `$media:layered_image` |
| `ets/entryability/EntryAbility.ets` | 应用启动入口（50 行） | 创建窗口 → 读本地配置 → `applyColorMode()` 设定深浅色 → `enableImmersive()` 沉浸式 → `syncSystemBars()` 同步系统栏 → 加载 `pages/Index`。**这里决定启动瞬间是深色还是浅色**，避免白闪 |
| `ets/pages/Index.ets` | 页面容器 + 业务状态机（695 行，最核心） | 三个页签的切换与共享状态；取码流程（请求 → 解码 → 计时）；自动刷新与有效期两个定时器；剪贴板复制；二维码本地识别；把数据以 `@Prop` 下发给三个 View。**改交互逻辑主要看这里** |

---

## 四、界面 `entry/src/main/ets/views/`

三个页面都是纯展示组件，自身不持有业务状态，数据由 `Index.ets` 传入。

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `HomeView.ets` | 主界面（290 行） | 二维码卡片、双倒计时（自动刷新 / 有效期）、取码 / 解析 / 复制按钮、解析结果区。文件头注释说明了**为什么卡片和按钮没有用沉浸材质**——官方 `systemMaterial` 只在弹窗类 / Slider / Toggle / Select / Navigation 标题栏生效，普通组件调用无效 |
| `SettingsView.ets` | 设置页（491 行） | 服务端地址与 Token、取码参数（自动刷新间隔、有效期）、外观（深浅色 / 界面风格）、语言、沉浸光感三档、关于。主题与光感切换立即生效，其余项点保存才写盘 |
| `StatusView.ets` | 服务器状态页（211 行） | 概况卡片 + 逐项服务列表，数据来自 isMaiDown 公开接口（无需鉴权） |

---

## 五、公共逻辑 `entry/src/main/ets/common/`

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `Config.ets` | 全局常量（15 行） | 默认服务端地址、默认 Token 占位、状态接口 `https://mai.chongxi.us/api/bot`。默认值与 Android 版一致，便于同一个服务端同时服务两端 |
| `Net.ets` | 网络层（87 行） | 取二维码图片、取 JSON、ArrayBuffer → base64、字节 → PixelMap、把各种失败归一成可读的中文原因。所有请求的超时与错误处理集中在这里 |
| `Qr.ets` | 本地二维码识别（49 行） | 导出 `decodeQr(buffer, ctx)`，走 ScanKit 的 `detectBarcode`，把相册选中的图片解出文本。不联网 |
| `Status.ets` | 状态接口解析（123 行） | `ServiceItem` / `StatusSnapshot` / `stateColor()`：把服务端返回的广播、延迟、在线人数等原始字段整理成可渲染结构，并给出状态色 |
| `Store.ets` | 配置持久化（80 行） | `SettingsData` + `SettingsStore`，基于 `preferences`。读写时做范围收敛（如间隔秒数上下限），避免脏值导致定时器异常 |
| `Theme.ets` | 深浅色与系统栏（59 行） | `applyColorMode()` 通过 `setColorMode` 让应用独立于系统深浅色；`isSystemDark()` 判断当前实际模式；`syncSystemBars()` 让状态栏 / 导航栏图标与背景同色；`enableImmersive()` 开沉浸式 |
| `Material.ets` | 沉浸光感材质封装（128 行） | 对官方 `uiMaterial.ImmersiveMaterial` 的封装：按「弹窗 / Slider / Toggle / Select / Navigation 标题栏」这些**官方允许的生效范围**提供三档强度并提供兜底。文件头记录了踩坑结论：普通组件调用 `systemMaterial()` 不会显示材质 |
| `Util.ets` | 小工具（30 行） | `fmtClock()` 秒 → `mm:ss`（超 1 小时带小时位）、`fmtTime()` 时间戳格式化、`isHttpUrl()` 地址校验 |

---

## 六、资源 `entry/src/main/resources/`

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `base/element/string.json` | 中文文案（简体，默认语言） | 87 条 |
| `base/element/color.json` | 浅色配色 | 17 条，界面所有颜色都从这里取 |
| `dark/element/color.json` | 深色配色 | 17 条，与浅色**一一对应**，新增颜色必须两边同时加，否则深色下会回落到浅色值 |
| `en_US/element/string.json` | 英文文案 | 87 条，与中文键名完全对应 |
| `zh_TW/element/string.json` | 繁体中文文案 | 87 条，同上 |
| `base/profile/main_pages.json` | 路由表 | 只注册 `pages/Index` 一个页面 |
| `base/profile/network_config.json` | 网络安全配置 | `cleartextTrafficPermitted: true`，允许明文 HTTP——自建服务端常是内网 `http://`，关掉会直接连不上 |
| `base/media/background.png` | 分层图标底层 | 与 `foreground.png` 组成自适应图标 |
| `base/media/foreground.png` | 分层图标前景层 | 同上 |
| `base/media/layered_image.json` | 分层图标声明 | 把 `background` 与 `foreground` 绑成 `$media:layered_image`，供 `module.json5` 引用 |
| `base/media/startIcon.png` | 启动图标 | 启动窗口占位图 |
| `base/media/ic_home.svg` | 页签图标：主页 | 24×24 |
| `base/media/ic_server.svg` | 页签图标：服务器状态 | 24×24 |
| `base/media/ic_settings.svg` | 页签图标：设置 | 24×24 |
| `base/media/ic_qr.svg` | 空态插图：二维码 | 64×64 |
| `base/media/ic_lock.svg` | 空态插图：未配置 | 24×24 |

---

## 七、构建与签名脚本

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `build_hap.sh` | Linux / macOS 一站式构建（42 行） | 用 HarmonyOS **命令行工具**（`HOS_TOOLS` 指向 command-line-tools 根目录）编译，再调 `sign_local.sh` 自签。无图形界面环境用这个 |
| `build_hap_win.sh` | Windows 一站式构建（104 行） | 用 **DevEco Studio 自带的 node + hvigor** 编译，再自签。与上一个的区别只是工具来源不同 |
| `build_hap.bat` | Windows 双击入口（27 行） | 只做转发到 `build_hap_win.sh`。历史坑：早版本直接调 `hvigorw.bat`，而工程里并没有这个包装脚本，双击必然报错 |
| `sign_local.sh` | 本地自签（111 行） | 现场生成 `Root CA → Sub CA → 应用证书 / Profile 证书` 三级链，按 `bundle-name` 生成 profile，`sign-app` 后自动 `verify-app` 自检。**适用于 OpenHarmony 设备 / 模拟器 / 内部测试**；华为零售机需 AGC 签名，此脚本签的包装不上 |

> 说明：`sign_local.sh` 里的 `PWD_KS=123456` 是本机自签证书的默认口令，**证书本体不入库**（生成在 `entry/build/.../sign/`，已被忽略）。

---

## 八、文档与其他

| 文件 | 作用 | 关键内容 / 注意 |
|---|---|---|
| `README.md` | 项目说明 | 功能对照、已构建版本、三种构建方式、版本与 SDK、行为细节 |
| `FILES.md` | 本文件 | 逐文件说明 |
| `LICENSE` | GPL-3.0 全文 | 35,149 字节，GitHub 据此识别仓库协议为 GPL-3.0 |
| `.gitignore` | 忽略规则 | 排除 `/.hvigor/`、`/.idea/`、`/oh_modules/`、`/build/`、`**/build/`、`local.properties`、`*.hap`、`*.hsp`、`*.har` |
| `preview-hap-1.1.0H.png` | 1.1.0H 界面预览图 | 2640×1960，浅色 / 深色并排 |
| `preview-hap-1.2.0H.png` | 1.2.0H 界面预览图 | 2640×1960，含沉浸式状态栏效果 |

---

## 被忽略的目录（不随仓库分发）

| 路径 | 内容 | 为什么忽略 |
|---|---|---|
| `.hvigor/` | hvigor 缓存、依赖图、构建报告、性能记录 | 纯本地产物，换机器重新生成 |
| `entry/build/` | 编译中间件、`modules.abc`、`resources.index`、未签名 HAP、**签名证书与私钥** | 体积大且含签名材料，绝不能入库 |
| `*.hap` | 已签名安装包 | 通过 GitHub Releases 分发，不进源码树 |

---

## 想改什么，看哪里

| 需求 | 改哪个文件 |
|---|---|
| 改版本号 / 包名 | `AppScope/app.json5` |
| 改默认服务端地址、Token 占位 | `entry/src/main/ets/common/Config.ets` |
| 改界面文案 | `entry/src/main/resources/{base,en_US,zh_TW}/element/string.json`（三份都要改） |
| 改配色 | `entry/src/main/resources/base/element/color.json` + `dark/element/color.json`（两份都要改） |
| 改主界面布局 | `entry/src/main/ets/views/HomeView.ets` |
| 改设置项 | `entry/src/main/ets/views/SettingsView.ets` + `common/Store.ets`（持久化字段） |
| 改取码流程 / 定时器 | `entry/src/main/ets/pages/Index.ets` |
| 改接口地址或解析 | `common/Config.ets` + `common/Status.ets` / `common/Net.ets` |
| 调 SDK 版本 | `build-profile.json5` 的 `compatibleSdkVersion`（**不能低于 26.0.0**，沉浸光感依赖它） |
