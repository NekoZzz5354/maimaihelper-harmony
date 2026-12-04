import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Config } from './Config';

/** 一份完整的用户配置。 */
export class SettingsData {
  url: string = Config.DEFAULT_URL;
  token: string = Config.DEFAULT_TOKEN;
  auto: boolean = false;
  interval: number = 60;
  ttl: number = 300;
  theme: string = 'auto';
  /** 底部页签是否启用沉浸光感材质（组件级覆盖开关）。 */
  material: boolean = true;
  /** 材质厚度键名：ultra_thin | thin | regular | thick | ultra_thick。 */
  materialStyle: string = 'regular';
}

/**
 * 配置持久化。
 *
 * <p>HarmonyOS 的 preferences 只能存基本类型，这里统一收发、做范围收敛，
 * 免得用户把间隔填成 1 秒把服务端打挂。
 */
export class SettingsStore {
  private static store: preferences.Preferences | null = null;

  static async init(context: common.UIAbilityContext): Promise<void> {
    if (SettingsStore.store !== null) {
      return;
    }
    SettingsStore.store = await preferences.getPreferences(context, Config.PREFS_NAME);
  }

  static load(): SettingsData {
    const data = new SettingsData();
    const store = SettingsStore.store;
    if (store === null) {
      return data;
    }
    data.url = String(store.getSync('url', Config.DEFAULT_URL));
    data.token = String(store.getSync('token', Config.DEFAULT_TOKEN));
    data.auto = Boolean(store.getSync('auto', false));
    data.interval = SettingsStore.clamp(Number(store.getSync('interval', 60)), Config.MIN_INTERVAL, 3600);
    data.ttl = SettingsStore.clamp(Number(store.getSync('ttl', 300)), 10, Config.MAX_TTL);
    data.theme = String(store.getSync('theme', 'auto'));
    data.material = Boolean(store.getSync('material', true));
    data.materialStyle = String(store.getSync('materialStyle', 'regular'));
    return data;
  }

  static save(data: SettingsData): void {
    const store = SettingsStore.store;
    if (store === null) {
      return;
    }
    store.putSync('url', data.url);
    store.putSync('token', data.token);
    store.putSync('auto', data.auto);
    store.putSync('interval', SettingsStore.clamp(data.interval, Config.MIN_INTERVAL, 3600));
    store.putSync('ttl', SettingsStore.clamp(data.ttl, 10, Config.MAX_TTL));
    store.putSync('theme', data.theme);
    store.putSync('material', data.material);
    store.putSync('materialStyle', data.materialStyle);
    store.flush();
  }

  private static clamp(value: number, min: number, max: number): number {
    if (isNaN(value)) {
      return min;
    }
    if (value < min) {
      return min;
    }
    if (value > max) {
      return max;
    }
    return Math.round(value);
  }
}
