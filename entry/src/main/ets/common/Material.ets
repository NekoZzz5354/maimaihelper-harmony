import { uiMaterial } from '@kit.ArkUI';

/**
 * 沉浸光感材质（官方 {@link uiMaterial.ImmersiveMaterial}）。
 *
 * <p><b>生效范围（官方限制，踩过坑）</b>：普通组件上调用 {@code systemMaterial()} 并不会
 * 显示沉浸材质。按官方文档，除了弹窗类、Slider、Toggle、Select 等少数几个组件可在整个
 * 页面生效外，其余组件只在两处生效：
 * <ul>
 *   <li>{@code Navigation} / {@code NavDestination} 的标题栏</li>
 *   <li>{@code barPosition} 为 {@code BarPosition.End} 的底部 TabBar</li>
 * </ul>
 * 本应用没有 Navigation，唯一合法的生效点是底部页签栏，所以材质只做在那一处。
 * 卡片、按钮、胶囊如果在这里设 material，代码能编过、但屏幕上什么都不会变——
 * 需要近似效果时应该用「半透明底色 + blur + 圆角」自行模拟，别指望 systemMaterial。
 *
 * <p><b>概念区分</b>：
 * <ul>
 *   <li>「等级」= {@code getGlobalMaterialLevel()}，设备算力档位（EXQUISITE / GENTLE /
 *       SMOOTH），由硬件决定，应用改不了，只能读出来展示。</li>
 *   <li>「材质厚度」= {@code ImmersiveStyle}（ULTRA_THIN→ULTRA_THICK），是可调的样式。</li>
 * </ul>
 */
export class Materials {
  /** 系统能力探测结果缓存：-1 未探测，0 不支持，1 支持。 */
  private static supportCache: number = -1;

  /** 当前设备是否支持沉浸材质。 */
  static supported(): boolean {
    if (Materials.supportCache < 0) {
      let ok: boolean = false;
      try {
        ok = uiMaterial.isImmersiveMaterialSupported();
      } catch (err) {
        ok = false;
      }
      Materials.supportCache = ok ? 1 : 0;
    }
    return Materials.supportCache === 1;
  }

  /** 可选的材质厚度，顺序由薄到厚；键名用于持久化，改键名会让老配置回落默认值。 */
  static styleKeys(): string[] {
    return ['ultra_thin', 'thin', 'regular', 'thick', 'ultra_thick'];
  }

  /** 键名 → 枚举。未知值按 REGULAR 处理。 */
  private static toStyle(key: string): uiMaterial.ImmersiveStyle {
    if (key === 'ultra_thin') {
      return uiMaterial.ImmersiveStyle.ULTRA_THIN;
    }
    if (key === 'thin') {
      return uiMaterial.ImmersiveStyle.THIN;
    }
    if (key === 'thick') {
      return uiMaterial.ImmersiveStyle.THICK;
    }
    if (key === 'ultra_thick') {
      return uiMaterial.ImmersiveStyle.ULTRA_THICK;
    }
    return uiMaterial.ImmersiveStyle.REGULAR;
  }

  /**
   * 底部页签栏的材质。
   *
   * @param styleKey 材质厚度键名（见 {@link Materials.styleKeys}）
   * @returns 设备不支持时返回 undefined，调用方应退回普通毛玻璃
   */
  static tabBar(styleKey: string): uiMaterial.ImmersiveMaterial | undefined {
    if (!Materials.supported()) {
      return undefined;
    }
    try {
      return new uiMaterial.ImmersiveMaterial({
        style: Materials.toStyle(styleKey),
        colorInvert: false,
        applyShadow: true,
        interactive: false,
        lightEffect: null
      });
    } catch (err) {
      return undefined;
    }
  }

  /** 设备算力档位：high / medium / low。读不到时返回空串。 */
  static deviceLevel(): string {
    try {
      const level: uiMaterial.MaterialLevel = uiMaterial.getGlobalMaterialLevel();
      if (level === uiMaterial.MaterialLevel.EXQUISITE) {
        return 'high';
      }
      if (level === uiMaterial.MaterialLevel.GENTLE) {
        return 'medium';
      }
      return 'low';
    } catch (err) {
      return '';
    }
  }

  /**
   * 应用级材质状态，来自 module.json5 的 metadata。
   *
   * <p>返回 enable / disable / default 之一，读不到时返回空串。
   * 注意这是「应用级」配置，disable 时组件级设置一律无效。
   */
  static appState(): string {
    try {
      const info: uiMaterial.MaterialInfo = uiMaterial.getMaterialInfo();
      if (info.state === uiMaterial.MaterialState.ENABLE) {
        return 'enable';
      }
      if (info.state === uiMaterial.MaterialState.DISABLE) {
        return 'disable';
      }
      return 'default';
    } catch (err) {
      return '';
    }
  }

  /** 应用级被禁用时，组件级设置不会生效——设置页要据此给出提示并禁掉开关。 */
  static appAllowsComponentOverride(): boolean {
    return Materials.appState() !== 'disable';
  }
}
