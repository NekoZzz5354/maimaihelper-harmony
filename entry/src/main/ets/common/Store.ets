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
  /** 底部悬浮页签的 HDS 沉浸光感档位，默认跟随系统策略（ADAPTIVE = 10）。 */
  materialLevel: number = 10;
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
    data.materialLevel = Number(store.getSync('materialLevel', 10));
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
    store.putSync('materialLevel', data.materialLevel);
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
