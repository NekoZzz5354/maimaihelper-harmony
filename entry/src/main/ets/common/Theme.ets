import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

const TAG: string = 'MaimaiHelperTheme';

/**
 * 应用级深浅色 + 系统栏配套处理。
 *
 * <p>HarmonyOS 的 setColorMode 是系统能力：资源目录 dark/element 会自动切换，
 * 过渡由系统合成，天然的「平滑切换」——不用像 Android 那样自己截屏做幕布。
 *
 * <p>沉浸式要两件事同时到位：
 * 1. 窗口布局铺满（setWindowLayoutFullScreen），内容才画到状态栏/导航条底下；
 * 2. 系统栏自身透明、图标颜色随深浅色反转，否则浅底上的白图标会看不见。
 * 只做第 1 步会出现「栏还在、内容被顶下去」的假沉浸，这里两个一起做。
 */
export function applyColorMode(context: common.UIAbilityContext, theme: string): void {
  let mode: ConfigurationConstant.ColorMode =
    ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
  if (theme === 'light') {
    mode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
  } else if (theme === 'dark') {
    mode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
  }
  context.getApplicationContext().setColorMode(mode);
  const dark: boolean = theme === 'dark'
    || (theme === 'auto' && isSystemDark(context));
  syncSystemBars(context, dark);
}

/** 当前资源是否走深色（跟随系统时用得到）。 */
export function isSystemDark(context: common.UIAbilityContext): boolean {
  return context.config.colorMode === ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
}

/** 系统栏透明 + 图标反色，配合铺满布局才是真沉浸。 */
export function syncSystemBars(context: common.UIAbilityContext, dark: boolean): void {
  window.getLastWindow(context).then((win: window.Window) => {
    const color: string = dark ? '#FFFFFF' : '#000000';
    win.setWindowSystemBarProperties({
      statusBarColor: '#00000000',
      navigationBarColor: '#00000000',
      statusBarContentColor: color,
      navigationBarContentColor: color
    }).catch((err: Error) => {
      hilog.warn(0x0000, TAG, 'system bar props failed: %{public}s', err.message);
    });
  }).catch((err: Error) => {
    hilog.warn(0x0000, TAG, 'getLastWindow failed: %{public}s', err.message);
  });
}

/** 窗口铺满：内容延伸到状态栏与导航条下面，避让交给页面里的安全区内边距。 */
export function enableImmersive(win: window.Window): void {
  win.setWindowLayoutFullScreen(true).catch((err: Error) => {
    hilog.warn(0x0000, TAG, 'layout full screen failed: %{public}s', err.message);
  });
}
