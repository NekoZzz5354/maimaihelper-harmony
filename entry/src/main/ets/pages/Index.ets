import { promptAction, SymbolGlyphModifier, uiMaterial } from '@kit.ArkUI';
import { pasteboard, BusinessError } from '@kit.BasicServicesKit';
import { i18n } from '@kit.LocalizationKit';
import { common } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';

import { Config } from '../common/Config';
import { SettingsData, SettingsStore } from '../common/Store';
import { QrResponse, requestQr, toBase64 } from '../common/Net';
import { decodeQr } from '../common/Qr';
import { StatusSnapshot, fetchStatus } from '../common/Status';
import { isHttpUrl } from '../common/Util';
import { applyColorMode } from '../common/Theme';
import { Materials } from '../common/Material';
import { HomeView } from '../views/HomeView';
import { StatusView } from '../views/StatusView';
import { SettingsView } from '../views/SettingsView';

/**
 * 应用主页面。
 *
 * <p>取码状态机、定时器、网络请求都收在这里；三个子视图只做展示。
 * 二维码用 base64 字符串传给子组件，避免 PixelMap 跨组件拷贝——
 * PixelMap 只留在这里给识别用。
 */
@Entry
@Component
struct Index {
  @State tab: number = 0;
  /** 沉浸式安全区（vp）：窗口铺满后由代码避让，分别是状态栏与底部手势/导航条高度。 */
  @State topInset: number = 0;
  @State bottomInset: number = 0;
  private win: window.Window | null = null;
  private tabs: TabsController = new TabsController();
  /**
   * 底部页签栏的沉浸材质；设备不支持或用户关闭时为 undefined，退回原来的毛玻璃。
   *
   * <p>材质对象按官方建议在生命周期里建一次，配置变了再重建（见 rebuildBarMaterial），
   * 不放在 build() 里，否则每次重建都会新造一个对象。
   */
  private barMat: uiMaterial.ImmersiveMaterial | undefined = undefined;
  /** 材质此刻是否真的在生效（支持 + 应用级允许 + 用户开启），属性分支要用到。 */
  @State private barMaterialOn: boolean = false;
  /** 页签切换时内容的淡入与上移，由 playTabSwitch 驱动。 */
  @State private tabAlpha: number = 1;
  @State private tabShift: number = 0;

  // 取码
  @State qrImage: string = '';
  @State qrState: string = 'idle';
  @State qrDetail: string = '';
  @State qrText: string = '';
  @State ttlLeft: number = 0;
  @State nextLeft: number = 0;
  @State parseBusy: boolean = false;

  // 配置镜像
  @State cfgUrl: string = Config.DEFAULT_URL;
  @State cfgToken: string = Config.DEFAULT_TOKEN;
  @State autoOn: boolean = false;
  @State autoInterval: number = 60;
  @State ttlSeconds: number = 300;
  @State theme: string = 'auto';
  @State langTag: string = 'zh-Hans';
  /** 是否启用底部页签的沉浸材质（组件级覆盖开关）。 */
  @State matEnabled: boolean = true;
  /** 材质厚度键名，见 Materials.styleKeys()。 */
  @State matStyle: string = 'regular';

  // 状态页
  @State snapshot: StatusSnapshot = new StatusSnapshot();
  @State statusState: string = 'idle';
  @State statusError: string = '';

  private qrBuffer: ArrayBuffer | null = null;
  private fetchedAt: number = 0;
  private nextAt: number = 0;
  private seq: number = 0;
  private timer: number = -1;

  aboutToAppear(): void {
    const ctx = getContext(this) as common.UIAbilityContext;
    SettingsStore.init(ctx).then(() => {
      this.applySettings(SettingsStore.load());
      this.refreshIdleState();
    }).catch((err: Error) => {
      this.qrState = 'unset';
    });
    this.startTimer();
    this.loadStatus(false);
    this.bindInsets();
  }

  aboutToDisappear(): void {
    this.stopTimer();
  }

  onPageShow(): void {
    this.startTimer();
  }

  onPageHide(): void {
    this.stopTimer();
  }

  // ---------------------------------------------------------- 沉浸式

  /**
   * 读取状态栏 / 导航条高度，窗口铺满后靠内边距避让。
   *
   * <p>窗口已经在 EntryAbility 里设成铺满（setWindowLayoutFullScreen），
   * 这里只负责把「被系统栏盖住的那一条」还回去；旋转、折叠、手势导航切换都会触发回调重算，
   * 不写死数值。三键导航没有指示条，用 TYPE_SYSTEM 的底边兜底。
   */
  private bindInsets(): void {
    window.getLastWindow(getContext(this)).then((win: window.Window) => {
      this.win = win;
      this.readInsets(win);
      win.on('avoidAreaChange', () => {
        this.readInsets(win);
      });
    }).catch((err: Error) => {
    });
  }

  private readInsets(win: window.Window): void {
    try {
      const sys = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM);
      this.topInset = px2vp(sys.topRect.height);
      let bottom: number = px2vp(sys.bottomRect.height);
      // 手势导航才有指示条；三键导航下取 TYPE_SYSTEM 的底边，取不到就沿用上一个值
      try {
        const indicator = win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR);
        bottom = Math.max(bottom, px2vp(indicator.bottomRect.height));
      } catch (err) {
      }
      this.bottomInset = bottom;
    } catch (err) {
    }
  }

  private switchTab(index: number): void {
    if (this.tab === index) {
      return;
    }
    this.tab = index;
    this.playTabSwitch();
    this.onTabShown(index);
  }

  /** 程序内跳页：走官方 TabsController，标题与页签状态一起跟上。 */
  private goTab(index: number): void {
    if (this.tab !== index) {
      this.tab = index;
      this.playTabSwitch();
      this.tabs.changeIndex(index);
    }
    this.onTabShown(index);
  }

  /**
   * 页签切换的内容过渡：淡入 + 轻微上移。
   *
   * <p>先把属性打到起始值（不带动画，直接生效），再用 animateTo 拉到终值，
   * 这样每次切页都从确定的起点起跑。Tabs 自身只负责栏内的指示器位移，
   * 内容过渡交给这里，两者叠加看起来才是连贯的一次切换。
   */
  private playTabSwitch(): void {
    this.tabAlpha = 0;
    this.tabShift = 12;
    animateTo({ duration: 220, curve: Curve.FastOutSlowIn }, () => {
      this.tabAlpha = 1;
      this.tabShift = 0;
    });
  }

  /**
   * 悬浮页签样式。材质不可用时返回 undefined，让 Tabs 保持原来的全宽栏。
   *
   * <p>侧边距与底部间距都按安全区算：手势条区域不再被栏体盖住，
   * 悬浮栏才有「浮在内容上」而不是「贴死在底边」的观感。
   */
  private floatingBar(): FloatingTabBarStyle | undefined {
    const mat = this.barMat;
    if (mat === undefined) {
      return undefined;
    }
    return {
      barSideMargin: 12,
      barBottomMargin: 6,
      maskColor: Color.Transparent,
      systemMaterial: mat
    };
  }

  private onTabShown(index: number): void {
    if (index === 1) {
      this.loadStatus(false).catch((err: Error) => {
      });
    }
    if (index === 2) {
      this.refreshIdleState();
    }
  }

  // ---------------------------------------------------------- 配置

  private applySettings(data: SettingsData): void {
    this.cfgUrl = data.url;
    this.cfgToken = data.token;
    this.autoOn = data.auto;
    this.autoInterval = data.interval;
    this.ttlSeconds = data.ttl;
    this.theme = data.theme;
    this.matEnabled = data.material;
    this.matStyle = data.materialStyle;
    this.rebuildBarMaterial();
    if (this.autoOn) {
      this.planNext();
    }
  }

  /**
   * 重建页签栏材质。
   *
   * <p>开关关掉、设备不支持、或应用级被禁用时都得到 undefined，
   * floatingBar() 据此退回全宽毛玻璃栏。
   */
  private rebuildBarMaterial(): void {
    if (!this.matEnabled || !Materials.appAllowsComponentOverride()) {
      this.barMat = undefined;
      this.barMaterialOn = false;
      return;
    }
    this.barMat = Materials.tabBar(this.matStyle);
    this.barMaterialOn = this.barMat !== undefined;
  }

  private currentSettings(): SettingsData {
    const data = new SettingsData();
    data.url = this.cfgUrl;
    data.token = this.cfgToken;
    data.auto = this.autoOn;
    data.interval = this.autoInterval;
    data.ttl = this.ttlSeconds;
    data.theme = this.theme;
    data.material = this.matEnabled;
    data.materialStyle = this.matStyle;
    return data;
  }

  private configured(): boolean {
    const url = this.cfgUrl.trim();
    return isHttpUrl(url) && url.indexOf('0.0.0.0') < 0;
  }

  private refreshIdleState(): void {
    if (!this.configured()) {
      this.qrState = 'unset';
    } else if (this.qrState === 'unset') {
      this.qrState = 'idle';
    }
  }

  private requestUrl(): string {
    const base = this.cfgUrl.trim();
    const token = this.cfgToken.trim();
    return base + '?token=' + encodeURIComponent(token);
  }

  // ---------------------------------------------------------- 取码

  private async doFetch(silent: boolean): Promise<void> {
    if (!this.configured()) {
      this.qrState = 'unset';
      this.goTab(2);
      return;
    }
    const my = ++this.seq;
    if (!silent) {
      this.qrState = 'loading';
      this.qrDetail = '';
    }
    const res: QrResponse = await requestQr(this.requestUrl());
    if (my !== this.seq) {
      return;
    }
    if (!res.ok || res.buffer === null) {
      if (!silent) {
        this.qrState = 'error';
        this.qrDetail = res.message;
      }
      return;
    }
    const base64 = toBase64(res.buffer);
    this.qrBuffer = res.buffer;
    this.qrImage = 'data:image/png;base64,' + base64;
    this.qrText = '';
    this.qrDetail = '';
    this.fetchedAt = Date.now();
    this.qrState = 'ready';
    this.ttlLeft = this.ttlSeconds;
    this.planNext();
  }

  private planNext(): void {
    if (this.autoOn && this.autoInterval > 0) {
      this.nextAt = Date.now() + this.autoInterval * 1000;
      this.nextLeft = this.autoInterval;
    } else {
      this.nextAt = 0;
      this.nextLeft = 0;
    }
  }

  /**
   * 到期立即隐藏并作废旧票据：向服务端要一张但直接丢掉，
   * 手上的图即使被人看到也已经失效——和 Android 版行为一致。
   */
  private expire(): void {
    if (this.qrState !== 'ready') {
      return;
    }
    const url = this.requestUrl();
    this.qrState = 'expired';
    this.qrImage = '';
    this.qrText = '';
    this.ttlLeft = 0;
    this.qrBuffer = null;
    requestQr(url).catch((err: Error) => {
    });
  }

  private async doParse(): Promise<void> {
    const buffer = this.qrBuffer;
    if (buffer === null) {
      this.toast($r('app.string.toast_copy_failed'));
      return;
    }
    this.parseBusy = true;
    const ctx = getContext(this) as common.UIAbilityContext;
    const text = await decodeQr(buffer, ctx);
    this.parseBusy = false;
    if (text.length === 0) {
      this.toast($r('app.string.toast_parse_failed'));
      return;
    }
    this.qrText = text;
  }

  private doCopy(): void {
    if (this.qrText.length === 0) {
      this.toast($r('app.string.toast_copy_failed'));
      return;
    }
    const data = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, this.qrText);
    pasteboard.getSystemPasteboard().setData(data).then(() => {
      this.toast($r('app.string.toast_copied'));
    }).catch((err: BusinessError) => {
      this.toast($r('app.string.toast_copy_failed'));
    });
  }

  // ---------------------------------------------------------- 定时

  private startTimer(): void {
    if (this.timer >= 0) {
      return;
    }
    this.timer = setInterval(() => {
      this.tick();
    }, 1000);
  }

  private stopTimer(): void {
    if (this.timer >= 0) {
      clearInterval(this.timer);
      this.timer = -1;
    }
  }

  private tick(): void {
    const now = Date.now();
    if (this.qrState === 'ready') {
      const left = Math.max(0, Math.ceil((this.fetchedAt + this.ttlSeconds * 1000 - now) / 1000));
      this.ttlLeft = left;
      if (left <= 0) {
        this.expire();
      }
    }
    if (this.autoOn && this.nextAt > 0) {
      const left = Math.max(0, Math.ceil((this.nextAt - now) / 1000));
      this.nextLeft = left;
      if (left <= 0 && this.qrState !== 'loading') {
        this.nextAt = now + this.autoInterval * 1000;
        this.doFetch(true).catch((err: Error) => {
        });
      }
    }
  }

  // ---------------------------------------------------------- 状态页

  private async loadStatus(force: boolean): Promise<void> {
    if (this.statusState === 'loading') {
      return;
    }
    if (!force && this.snapshot.updatedAt > 0
      && Date.now() - this.snapshot.updatedAt < 60000) {
      return;
    }
    this.statusState = 'loading';
    try {
      const snap = await fetchStatus();
      this.snapshot = snap;
      this.statusState = 'ready';
      this.statusError = '';
    } catch (err) {
      const e = err as BusinessError;
      this.statusState = 'error';
      this.statusError = e.message === undefined ? '' : e.message;
    }
  }

  // ---------------------------------------------------------- 设置

  private saveSettings(url: string, token: string, auto: boolean, interval: number,
    ttl: number): void {
    if (!isHttpUrl(url) || url.indexOf('0.0.0.0') === 0) {
      this.toast($r('app.string.toast_bad_url'));
      return;
    }
    const data = new SettingsData();
    data.url = url;
    data.token = token;
    data.auto = auto;
    data.interval = Math.max(Config.MIN_INTERVAL, interval > 0 ? interval : Config.MIN_INTERVAL);
    data.ttl = Math.min(Config.MAX_TTL, ttl > 0 ? ttl : 300);
    data.theme = this.theme;
    // 材质配置是即时生效的，不在这个表单里，保存时必须原样带上，否则会被重置成默认值
    data.material = this.matEnabled;
    data.materialStyle = this.matStyle;
    SettingsStore.save(data);
    this.applySettings(data);
    if (!auto) {
      this.nextAt = 0;
      this.nextLeft = 0;
    }
    this.refreshIdleState();
    this.toast($r('app.string.toast_saved'));
    this.goTab(0);
  }

  private changeTheme(tag: string): void {
    if (this.theme === tag) {
      return;
    }
    this.theme = tag;
    const data = this.currentSettings();
    data.theme = tag;
    SettingsStore.save(data);
    applyColorMode(getContext(this) as common.UIAbilityContext, tag);
  }

  /**
   * 沉浸材质开关：立即生效并写盘。
   *
   * <p>这是「组件级覆盖」——只有在应用级（module.json5 的 metadata）没被 disable 时才有意义，
   * Material.rebuildBarMaterial 里已经做了这层判断。
   */
  private changeMaterial(enabled: boolean): void {
    if (this.matEnabled === enabled) {
      return;
    }
    this.matEnabled = enabled;
    this.rebuildBarMaterial();
    SettingsStore.save(this.currentSettings());
  }

  /** 材质厚度：立即生效并写盘。只是样式，不是设备等级。 */
  private changeMaterialStyle(styleKey: string): void {
    if (this.matStyle === styleKey) {
      return;
    }
    this.matStyle = styleKey;
    this.rebuildBarMaterial();
    SettingsStore.save(this.currentSettings());
  }

  private changeLanguage(tag: string): void {
    if (this.langTag === tag) {
      return;
    }
    this.langTag = tag;
    try {
      i18n.System.setAppPreferredLanguage(tag);
    } catch (err) {
      // 部分版本不支持运行时切换，下次启动会跟随系统
    }
  }

  private toast(message: ResourceStr): void {
    promptAction.showToast({ message: message, duration: 1800 });
  }

  // ---------------------------------------------------------- 视图

  private titleRes(): Resource {
    if (this.tab === 1) {
      return $r('app.string.tab_status');
    }
    if (this.tab === 2) {
      return $r('app.string.tab_settings');
    }
    return $r('app.string.app_title');
  }

  /**
   * 官方底部页签样式。
   *
   * <p>图标用系统符号（TabBarSymbol + SymbolGlyphModifier），选中态、文字大小与颜色
   * 全部交给 BottomTabBarStyle，不再自绘高亮块——上一版那块会跟着手指跑、
   * 还得手动夹边界，交给系统后既没有越界也没有裁切。
   */
  private tabStyle(symbol: Resource, label: Resource): BottomTabBarStyle {
    const normal: SymbolGlyphModifier = new SymbolGlyphModifier(symbol);
    const active: SymbolGlyphModifier = new SymbolGlyphModifier(symbol);
    const tabSymbol: TabBarSymbol = { normal: normal, selected: active };
    return new BottomTabBarStyle(tabSymbol, label)
      .iconStyle({
        selectedColor: $r('app.color.brand'),
        unselectedColor: $r('app.color.text_secondary')
      })
      .labelStyle({
        selectedColor: $r('app.color.brand'),
        unselectedColor: $r('app.color.text_secondary'),
        font: { size: 10, weight: FontWeight.Medium }
      });
  }

  build() {
    Column() {
      Row() {
        Text(this.titleRes())
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
          .layoutWeight(1)
      }
      .width('100%')
      .height(58)
      .padding({ left: 20, right: 20 })
      .margin({ top: this.topInset })
      .alignItems(VerticalAlign.Center)

      /*
       * 官方 Tabs：底部页签由系统绘制，选中态、图标着色、切换动画都不再自绘。
       * 背景有两种模式：材质生效时用沉浸光感（悬浮玻璃栏 + 栏内容重叠），
       * 否则退回 barBackgroundBlurStyle 的全宽毛玻璃。
       */
      Tabs({ barPosition: BarPosition.End, index: this.tab, controller: this.tabs }) {
        TabContent() {
          Column() {
            HomeView({
              qrImage: this.qrImage,
              qrState: this.qrState,
              ttlLeft: this.ttlLeft,
              nextLeft: this.nextLeft,
              autoOn: this.autoOn,
              qrText: this.qrText,
              parseBusy: this.parseBusy,
              detail: this.qrDetail,
              onFetch: (): void => {
                this.doFetch(false).catch((err: Error) => {
                });
              },
              onParse: (): void => {
                this.doParse().catch((err: Error) => {
                });
              },
              onCopy: (): void => {
                this.doCopy();
              },
              onOpenSettings: (): void => {
                this.goTab(2);
              }
            })
          }
          .width('100%')
          .height('100%')
          // 悬浮栏与内容重叠后，底部要留出栏高，否则最后一行会被玻璃压住
          .padding({ bottom: this.barMaterialOn ? 56 + this.bottomInset : 0 })
          .opacity(this.tabAlpha)
          .translate({ y: this.tabShift })
        }
        .tabBar(this.tabStyle($r('sys.symbol.house_fill'), $r('app.string.tab_home')))

        TabContent() {
          Column() {
            StatusView({
              snapshot: this.snapshot,
              state: this.statusState,
              message: this.statusError,
              onReload: (): void => {
                this.loadStatus(true).catch((err: Error) => {
                });
              }
            })
          }
          .width('100%')
          .height('100%')
          // 悬浮栏与内容重叠后，底部要留出栏高，否则最后一行会被玻璃压住
          .padding({ bottom: this.barMaterialOn ? 56 + this.bottomInset : 0 })
          .opacity(this.tabAlpha)
          .translate({ y: this.tabShift })
        }
        .tabBar(this.tabStyle($r('sys.symbol.dot_radiowaves_left_and_right'),
          $r('app.string.tab_status')))

        TabContent() {
          Column() {
            SettingsView({
              url: this.cfgUrl,
              token: this.cfgToken,
              auto: this.autoOn,
              interval: this.autoInterval,
              ttl: this.ttlSeconds,
              theme: this.theme,
              language: this.langTag,
              material: this.matEnabled,
              materialStyle: this.matStyle,
              onSave: (url: string, token: string, auto: boolean, interval: number,
                ttl: number): void => {
                this.saveSettings(url, token, auto, interval, ttl);
              },
              onTheme: (tag: string): void => {
                this.changeTheme(tag);
              },
              onLanguage: (tag: string): void => {
                this.changeLanguage(tag);
              },
              onMaterial: (enabled: boolean): void => {
                this.changeMaterial(enabled);
              },
              onMaterialStyle: (styleKey: string): void => {
                this.changeMaterialStyle(styleKey);
              }
            })
          }
          .width('100%')
          .height('100%')
          // 悬浮栏与内容重叠后，底部要留出栏高，否则最后一行会被玻璃压住
          .padding({ bottom: this.barMaterialOn ? 56 + this.bottomInset : 0 })
          .opacity(this.tabAlpha)
          .translate({ y: this.tabShift })
        }
        .tabBar(this.tabStyle($r('sys.symbol.gearshape_fill'), $r('app.string.tab_settings')))
      }
      .layoutWeight(1)
      .width('100%')
      .barMode(BarMode.Fixed)
      // 手势条高度算进栏高，材质才铺得到屏幕底
      .barHeight(56 + this.bottomInset)
      /*
       * 沉浸光感只在 barPosition 为 BarPosition.End 的底部 TabBar 生效。
       * 构造参数里已经给了，这里再显式声明一次，避免被后续属性覆盖后静默失效。
       */
      .barPosition(BarPosition.End)
      /*
       * 关键一步（之前漏了，导致材质完全看不出来）：
       * barOverlap(true) 让页签栏与内容重叠，内容滑到栏下方，材质才有东西可透。
       * 不设的话栏目区域背后是纯色页面底，玻璃层叠上去跟没有一样。
       */
      .barOverlap(this.barMaterialOn)
      .barFloatingStyle(this.floatingBar())
      /*
       * ImmersiveMaterial 会接管背景色/描边/阴影，官方明确不建议再叠 backgroundColor、
       * blur、shadow。材质生效时把毛玻璃置为 NONE，否则它会盖住材料层。
       */
      .barBackgroundBlurStyle(this.barMaterialOn ? BlurStyle.NONE : BlurStyle.COMPONENT_THICK)
      .barBackgroundColor(Color.Transparent)
      // 悬浮玻璃栏上再压一条分割线很脏，材质生效时去掉
      .divider(this.barMaterialOn ? null : { strokeWidth: 0.5, color: $r('app.color.divider') })
      .animationDuration(220)
      // 纵向滑动留给页面里的列表，避免上下滑时被 Tabs 抢去切页
      .scrollable(false)
      .onChange((index: number) => {
        this.switchTab(index);
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.bg'))
  }
}
