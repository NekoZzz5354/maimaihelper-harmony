import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SettingsStore } from '../common/Store';
import { applyColorMode, enableImmersive, isSystemDark, syncSystemBars } from '../common/Theme';

const TAG: string = 'MaimaiHelper';

export default class EntryAbility extends UIAbility {
  private contentLoaded: boolean = false;

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    // 先把配置读出来，再决定深/浅色，避免首帧按系统色画完再跳变
    SettingsStore.init(this.context).then(() => {
      applyColorMode(this.context, SettingsStore.load().theme);
    }).catch((err: Error) => {
      hilog.warn(0x0000, TAG, 'init prefs failed: %{public}s', err.message);
    });
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // 顺序很重要：先铺满窗口 + 定好系统栏颜色，再加载页面。
    // 反过来的话首帧会按「避让系统栏」排一次版，用户能看出界面往上顶了一下。
    windowStage.getMainWindow().then((win: window.Window) => {
      enableImmersive(win);
      return SettingsStore.init(this.context).then(() => {
        const theme: string = SettingsStore.load().theme;
        syncSystemBars(this.context,
          theme === 'dark' || (theme === 'auto' && isSystemDark(this.context)));
      });
    }).catch((err: Error) => {
      hilog.warn(0x0000, TAG, 'window setup failed: %{public}s', err.message);
      syncSystemBars(this.context, isSystemDark(this.context));
    }).then(() => {
      this.loadIndex(windowStage);
    });
  }

  private loadIndex(windowStage: window.WindowStage): void {
    if (this.contentLoaded) {
      return;
    }
    this.contentLoaded = true;
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(0x0000, TAG, 'loadContent failed: %{public}s', JSON.stringify(err));
      }
    });
  }
}
