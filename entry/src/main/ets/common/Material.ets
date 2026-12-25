import { hdsMaterial } from '@kit.UIDesignKit';

/** HDS 沉浸光感能力与材质档位工具。 */
export class Materials {
  private static typesCache: hdsMaterial.MaterialType[] | null = null;

  /** 查询设备支持的材质类型；失败时按不支持处理。 */
  static materialTypes(): hdsMaterial.MaterialType[] {
    if (Materials.typesCache === null) {
      try {
        Materials.typesCache = hdsMaterial.getSystemMaterialTypes();
      } catch (err) {
        Materials.typesCache = [];
      }
    }
    return Materials.typesCache;
  }

  /** 是否支持 IMMERSIVE 类型（强 / 均衡档位依赖它）。 */
  static supportsImmersive(): boolean {
    return Materials.materialTypes().indexOf(hdsMaterial.MaterialType.IMMERSIVE) >= 0;
  }

  /** 持久化数值转材质档位；不支持的强 / 均衡档位回落到弱（SMOOTH）。 */
  static normalizeLevel(value: number): hdsMaterial.MaterialLevel {
    let level: hdsMaterial.MaterialLevel = hdsMaterial.MaterialLevel.ADAPTIVE;
    if (value === hdsMaterial.MaterialLevel.EXQUISITE) {
      level = hdsMaterial.MaterialLevel.EXQUISITE;
    } else if (value === hdsMaterial.MaterialLevel.GENTLE) {
      level = hdsMaterial.MaterialLevel.GENTLE;
    } else if (value === hdsMaterial.MaterialLevel.SMOOTH) {
      level = hdsMaterial.MaterialLevel.SMOOTH;
    }
    if (!Materials.supportsImmersive() &&
      (level === hdsMaterial.MaterialLevel.EXQUISITE || level === hdsMaterial.MaterialLevel.GENTLE)) {
      return hdsMaterial.MaterialLevel.SMOOTH;
    }
    return level;
  }
}
