import { hdsMaterial } from '@kit.UIDesignKit';
import { Config } from '../common/Config';
import { Materials } from '../common/Material';

/**
 * 设置页：服务端、取码参数、外观、语言、HDS 页签材质、关于。
 * 主题、语言与材质等级切换立即生效，其余项点保存后写盘。
 *
 * <p>「沉浸光感」这一块使用 HDS 的材质接口：
 * <ul>
 *   <li><b>组件级开关</b>：控制 HdsTabs 底部页签是否使用 HDS 沉浸材质</li>
 *   <li><b>材质等级</b>：可调，映射 hdsMaterial.MaterialLevel 四档</li>
 *   <li><b>降级</b>：设备不支持 IMMERSIVE 时，强 / 均衡置灰并自动回落到弱</li>
 * </ul>
 */
@Component
export struct SettingsView {
  @Prop url: string = Config.DEFAULT_URL;
  @Prop token: string = Config.DEFAULT_TOKEN;
  @Prop auto: boolean = false;
  @Prop interval: number = 60;
  @Prop ttl: number = 300;
  @Prop theme: string = 'auto';
  @Prop language: string = 'zh-Hans';
  /** 底部悬浮页签的 HDS 沉浸光感档位，默认跟随系统。 */
  @Prop materialLevel: hdsMaterial.MaterialLevel = hdsMaterial.MaterialLevel.ADAPTIVE;

  @State urlDraft: string = '';
  @State tokenDraft: string = '';
  @State autoDraft: boolean = false;
  @State intervalDraft: string = '60';
  @State ttlDraft: string = '300';
  /** 设备是否支持 IMMERSIVE 材质。 */
  @State private supported: boolean = false;

  onSave: (url: string, token: string, auto: boolean, interval: number, ttl: number) => void =
    () => {
    };
  onTheme: (theme: string) => void = () => {
  };
  onLanguage: (tag: string) => void = () => {
  };
  onMaterialLevel: (level: hdsMaterial.MaterialLevel) => void = () => {
  };
  aboutToAppear(): void {
    this.supported = Materials.supportsImmersive();
    this.urlDraft = this.url;
    this.tokenDraft = this.token;
    this.autoDraft = this.auto;
    this.intervalDraft = '' + this.interval;
    this.ttlDraft = '' + this.ttl;
  }

  /** 强 / 均衡必须得到 IMMERSIVE 能力支持；弱档与自适应始终可用。 */
  private levelAvailable(level: hdsMaterial.MaterialLevel): boolean {
    if (level === hdsMaterial.MaterialLevel.EXQUISITE || level === hdsMaterial.MaterialLevel.GENTLE) {
      return this.supported;
    }
    return true;
  }

  private levelLabel(level: hdsMaterial.MaterialLevel): Resource {
    if (level === hdsMaterial.MaterialLevel.EXQUISITE) {
      return $r('app.string.material_level_exquisite');
    }
    if (level === hdsMaterial.MaterialLevel.GENTLE) {
      return $r('app.string.material_level_gentle');
    }
    if (level === hdsMaterial.MaterialLevel.SMOOTH) {
      return $r('app.string.material_level_smooth');
    }
    return $r('app.string.material_level_adaptive');
  }

  private levelDesc(level: hdsMaterial.MaterialLevel): Resource {
    if (level === hdsMaterial.MaterialLevel.EXQUISITE) {
      return $r('app.string.material_level_exquisite_desc');
    }
    if (level === hdsMaterial.MaterialLevel.GENTLE) {
      return $r('app.string.material_level_gentle_desc');
    }
    if (level === hdsMaterial.MaterialLevel.SMOOTH) {
      return $r('app.string.material_level_smooth_desc');
    }
    return $r('app.string.material_level_adaptive_desc');
  }

  private themeIndex(): number {
    if (this.theme === 'light') {
      return 1;
    }
    if (this.theme === 'dark') {
      return 2;
    }
    return 0;
  }

  @Builder
  sectionTitle(text: ResourceStr) {
    Text(text)
      .fontSize(12)
      .fontColor($r('app.color.text_secondary'))
      .width('100%')
      .padding({ left: 4, bottom: 8 })
  }

  @Builder
  hint(text: ResourceStr) {
    Text(text)
      .fontSize(11.5)
      .fontColor($r('app.color.text_secondary'))
      .width('100%')
      .padding({ left: 16, right: 16, bottom: 12 })
  }

  @Builder
  fieldRow(label: ResourceStr, value: string, hint: string, numeric: boolean, secret: boolean,
    onChange: (v: string) => void) {
    Row({ space: 10 }) {
      Text(label)
        .fontSize(14.5)
        .fontColor($r('app.color.text_primary'))
      TextInput({ text: value, placeholder: hint })
        .layoutWeight(1)
        .height(40)
        .fontSize(13.5)
        .textAlign(TextAlign.End)
        .backgroundColor(Color.Transparent)
        .padding({ left: 0, right: 0 })
        .showPasswordIcon(false)
        .type(secret ? InputType.Password : (numeric ? InputType.Number : InputType.Normal))
        .onChange((v: string) => onChange(v))
    }
    .width('100%')
    .padding({ left: 16, right: 12, top: 4, bottom: 4 })
  }

  @Builder
  themeItem(index: number, label: ResourceStr) {
    Text(label)
      .fontSize(13)
      .fontWeight(this.themeIndex() === index ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(this.themeIndex() === index
        ? $r('app.color.brand')
        : $r('app.color.text_secondary'))
      .textAlign(TextAlign.Center)
      .height(32)
      .layoutWeight(1)
      .borderRadius(8)
      .backgroundColor(this.themeIndex() === index ? $r('app.color.seg_selected') : Color.Transparent)
      .onClick(() => {
        if (index === 0) {
          this.onTheme('auto');
        } else if (index === 1) {
          this.onTheme('light');
        } else {
          this.onTheme('dark');
        }
      })
  }

  @Builder
  langItem(tag: string, label: ResourceStr) {
    Text(label)
      .fontSize(13)
      .fontWeight(this.language === tag ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(this.language === tag
        ? $r('app.color.brand')
        : $r('app.color.text_secondary'))
      .textAlign(TextAlign.Center)
      .height(32)
      .layoutWeight(1)
      .borderRadius(8)
      .backgroundColor(this.language === tag ? $r('app.color.seg_selected') : Color.Transparent)
      .onClick(() => this.onLanguage(tag))
  }

  /** HDS 沉浸光感档位：四档列表单选，选中后立即透传给悬浮页签并持久化。 */
  @Builder
  levelItem(level: hdsMaterial.MaterialLevel) {
    Row({ space: 12 }) {
      Column({ space: 3 }) {
        Text(this.levelLabel(level))
          .fontSize(14)
          .fontWeight(this.materialLevel === level ? FontWeight.Medium : FontWeight.Normal)
          .fontColor(this.materialLevel === level
            ? $r('app.color.brand')
            : $r('app.color.text_primary'))
        Text(this.levelDesc(level))
          .fontSize(11.5)
          .fontColor($r('app.color.text_secondary'))
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)

      Stack() {
        if (this.materialLevel === level) {
          Circle()
            .width(8)
            .height(8)
            .fill($r('app.color.brand'))
        }
      }
      .width(20)
      .height(20)
      .borderRadius(10)
      .border({
        width: 1.5,
        color: this.materialLevel === level ? $r('app.color.brand') : $r('app.color.text_secondary')
      })
    }
      .width('100%')
      .padding({ left: 16, right: 16, top: 10, bottom: 10 })
      .opacity(this.levelAvailable(level) ? 1 : 0.4)
      .onClick(() => {
        if (this.levelAvailable(level)) {
          this.onMaterialLevel(level);
        }
      })
  }

  build() {
    Scroll() {
      Column({ space: 16 }) {
        // ---- 服务端连接 ----
        Column() {
          this.sectionTitle($r('app.string.settings_connection'))
          Column() {
            this.fieldRow($r('app.string.settings_server_url'), this.urlDraft, 'http://host:port/path',
              false, false, (v: string) => {
                this.urlDraft = v;
              })
            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
            this.fieldRow($r('app.string.settings_server_token'), this.tokenDraft, 'token',
              false, true, (v: string) => {
                this.tokenDraft = v;
              })
            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
            Row({ space: 10 }) {
              Column({ space: 2 }) {
                Text($r('app.string.settings_auto_refresh'))
                  .fontSize(14.5)
                  .fontColor($r('app.color.text_primary'))
                Text($r('app.string.settings_auto_refresh_desc'))
                  .fontSize(11.5)
                  .fontColor($r('app.color.text_secondary'))
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Toggle({ type: ToggleType.Switch, isOn: this.autoDraft })
                .selectedColor($r('app.color.brand'))
                .onChange((on: boolean) => {
                  this.autoDraft = on;
                })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 10, bottom: 10 })

            if (this.autoDraft) {
              Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
              this.fieldRow($r('app.string.settings_interval'), this.intervalDraft,
                '' + Config.MIN_INTERVAL, true, false, (v: string) => {
                  this.intervalDraft = v;
                })
            }
            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
            this.fieldRow($r('app.string.settings_ttl'), this.ttlDraft, '300', true, false,
              (v: string) => {
                this.ttlDraft = v;
              })
          }
          .width('100%')
          .backgroundColor($r('app.color.card'))
          .borderRadius(18)
        }
        .width('100%')

        // ---- 外观 ----
        Column() {
          this.sectionTitle($r('app.string.settings_appearance'))
          Column({ space: 12 }) {
            Row() {
              Text($r('app.string.settings_theme'))
                .fontSize(14.5)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Row() {
                this.themeItem(0, $r('app.string.theme_auto'))
                this.themeItem(1, $r('app.string.theme_light'))
                this.themeItem(2, $r('app.string.theme_dark'))
              }
              .width(186)
              .padding(3)
              .backgroundColor($r('app.color.chip_bg'))
              .borderRadius(10)
            }
            .width('100%')

            Divider().color($r('app.color.divider'))

            Row() {
              Text($r('app.string.settings_language'))
                .fontSize(14.5)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Row() {
                this.langItem('zh-Hans', '简')
                this.langItem('zh-Hant', '繁')
                this.langItem('en-Latn-US', 'EN')
              }
              .width(150)
              .padding(3)
              .backgroundColor($r('app.color.chip_bg'))
              .borderRadius(10)
            }
            .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor($r('app.color.card'))
          .borderRadius(18)
        }
        .width('100%')

        // ---- 沉浸光感档位 ----
        Column() {
          this.sectionTitle($r('app.string.settings_material'))
          Column() {
            Column({ space: 2 }) {
              Text($r('app.string.material_level'))
                .fontSize(14.5)
                .fontColor($r('app.color.text_primary'))
                .width('100%')
              Text($r('app.string.material_level_note'))
                .fontSize(11.5)
                .fontColor($r('app.color.text_secondary'))
                .width('100%')
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding({ left: 16, right: 16, top: 12, bottom: 6 })

            this.levelItem(hdsMaterial.MaterialLevel.ADAPTIVE)
            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
            this.levelItem(hdsMaterial.MaterialLevel.EXQUISITE)
            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
            this.levelItem(hdsMaterial.MaterialLevel.GENTLE)
            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
            this.levelItem(hdsMaterial.MaterialLevel.SMOOTH)

            if (!this.supported) {
              Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
              this.hint($r('app.string.material_unsupported'))
            }
          }
          .width('100%')
          .padding({ top: 12, bottom: 4 })
          .backgroundColor($r('app.color.card'))
          .borderRadius(18)
        }
        .width('100%')

        Button($r('app.string.save'))
          .width('100%')
          .height(48)
          .fontSize(15)
          .backgroundColor($r('app.color.brand'))
          .fontColor($r('app.color.on_brand'))
          .onClick(() => {
            this.onSave(this.urlDraft.trim(), this.tokenDraft.trim(), this.autoDraft,
              Number(this.intervalDraft), Number(this.ttlDraft));
          })

        // ---- 关于 ----
        Column() {
          this.sectionTitle($r('app.string.settings_about'))
          Column() {
            Row() {
              Text($r('app.string.settings_version'))
                .fontSize(14.5)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Text(Config.VERSION)
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 14, bottom: 14 })

            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })

            Row({ space: 10 }) {
              Column({ space: 2 }) {
                Text($r('app.string.settings_license'))
                  .fontSize(14.5)
                  .fontColor($r('app.color.text_primary'))
                Text($r('app.string.settings_license_desc'))
                  .fontSize(11.5)
                  .fontColor($r('app.color.text_secondary'))
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 14 })
          }
          .width('100%')
          .backgroundColor($r('app.color.card'))
          .borderRadius(18)
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 4, bottom: 24 })
    }
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }
}
