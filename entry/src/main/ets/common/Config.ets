/**
 * 全局常量。默认值与 Android 版保持一致，方便同一个服务端同时服务两端。
 */
export class Config {
  static readonly DEFAULT_URL: string = 'http://0.0.0.0:16643/maimaihelper';
  static readonly DEFAULT_TOKEN: string = 'DO_NOT_USE_DEFAULT_TOKEN';
  /** isMaiDown 的公开状态接口，无需鉴权。 */
  static readonly STATUS_ENDPOINT: string = 'https://mai.chongxi.us/api/bot';
  static readonly VERSION: string = '1.2.1H-Fix2';
  /** 自动获取间隔下限，避免把服务端打满。 */
  static readonly MIN_INTERVAL: number = 60;
  /** 二维码有效期上限。 */
  static readonly MAX_TTL: number = 300;
  static readonly PREFS_NAME: string = 'maimai_settings';
}
