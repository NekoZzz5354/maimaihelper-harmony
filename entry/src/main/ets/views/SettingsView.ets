import { Config } from '../common/Config';
import { Materials } from '../common/Material';

/**
 * 设置页：服务端、取码参数、外观、语言、沉浸光感、关于。
 * 主题与沉浸光感切换立即生效，其余项点保存后写盘。
 *
 * <p>「沉浸光感」这一块只做与官方语义一致的事：
 * <ul>
 *   <li><b>组件级开关</b>：控制底部页签栏是否使用 ImmersiveMaterial（应用级已 enable 才有意义）</li>
 *   <li><b>设备等级</b>：只读展示 {@code getGlobalMaterialLevel()} 的结果，不给滑杆</li>
 *   <li><b>材质厚度</b>：可调，映射 ImmersiveStyle 五档；文案写「厚度」不写「等级」</li>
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
  /** 是否启用底部页签的沉浸材质（组件级覆盖）。 */
  @Prop material: boolean = true;
  /** 材质厚度键名。 */
  @Prop materialStyle: string = 'regular';

  @State urlDraft: string = '';
  @State tokenDraft: string = '';
  @State autoDraft: boolean = false;
  @State intervalDraft: string = '60';
  @State ttlDraft: string = '300';

  /** 设备是否支持沉浸材质。 */
  @State private supported: boolean = false;
  /** 应用级材质状态：enable / disable / default / 空串（读不到）。 */
  @State private appState: string = '';
  /** 设备算力档位：high / medium / low。 */
  @State private levelKey: string = '';

  onSave: (url: string, token: string, auto: boolean, interval: number, ttl: number) => void =
    () => {
    };
  onTheme: (theme: string) => void = () => {
  };
  onLanguage: (tag: string) => void = () => {
  };
  onMaterial: (enabled: boolean) => void = () => {
  };
  onMaterialStyle: (styleKey: string) => void = () => {
  };

  aboutToAppear(): void {
    this.supported = Materials.supported();
    this.appState = Materials.appState();
    this.levelKey = Materials.deviceLevel();
    this.urlDraft = this.url;
    this.tokenDraft = this.token;
    this.autoDraft = this.auto;
    this.intervalDraft = '' + this.interval;
    this.ttlDraft = '' + this.ttl;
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

  /** 材质控件是否可交互：设备得支持，且应用级不能是 disable。 */
  private materialUsable(): boolean {
    return this.supported && this.appState !== 'disable';
  }

  private levelRes(): Resource {
    if (this.levelKey === 'high') {
      return $r('app.string.material_level_high');
    }
    if (this.levelKey === 'medium') {
      return $r('app.string.material_level_medium');
    }
    if (this.levelKey === 'low') {
      return $r('app.string.material_level_low');
    }
    return $r('app.string.material_level_unknown');
  }

  private appStateRes(): Resource {
    if (this.appState === 'enable') {
      return $r('app.string.material_state_enable');
    }
    if (this.appState === 'disable') {
      return $r('app.string.material_state_disable');
    }
    if (this.appState === 'default') {
      return $r('app.string.material_state_default');
    }
    return $r('app.string.material_state_unknown');
  }

  private styleRes(key: string): Resource {
    if (key === 'ultra_thin') {
      return $r('app.string.material_style_ultra_thin');
    }
    if (key === 'thin') {
      return $r('app.string.material_style_thin');
    }
    if (key === 'thick') {
      return $r('app.string.material_style_thick');
    }
    if (key === 'ultra_thick') {
      return $r('app.string.material_style_ultra_thick');
    }
    return $r('app.string.material_style_regular');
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

  /** 材质厚度：五档单选，键名与 Materials.styleKeys() 对应。 */
  @Builder
  styleItem(key: string) {
    Text(this.styleRes(key))
      .fontSize(12.5)
      .fontWeight(this.materialStyle === key ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(this.materialStyle === key
        ? $r('app.color.brand')
        : $r('app.color.text_secondary'))
      .textAlign(TextAlign.Center)
      .height(30)
      .layoutWeight(1)
      .borderRadius(8)
      .backgroundColor(this.materialStyle === key
        ? $r('app.color.seg_selected')
        : Color.Transparent)
      .onClick(() => {
        if (this.materialUsable()) {
          this.onMaterialStyle(key);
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

        // ---- 沉浸光感 ----
        Column() {
          this.sectionTitle($r('app.string.settings_material'))
          Column() {
            // 组件级开关：只影响底部页签栏（系统里唯一对普通应用开放的材质位置）
            Row({ space: 10 }) {
              Column({ space: 2 }) {
                Text($r('app.string.material_bar_switch'))
                  .fontSize(14.5)
                  .fontColor($r('app.color.text_primary'))
                Text($r('app.string.material_bar_switch_desc'))
                  .fontSize(11.5)
                  .fontColor($r('app.color.text_secondary'))
              }
              .layoutWeight(1)
              .alignItems(HorizontalAlign.Start)

              Toggle({ type: ToggleType.Switch, isOn: this.material })
                .selectedColor($r('app.color.brand'))
                .enabled(this.materialUsable())
                .opacity(this.materialUsable() ? 1 : 0.4)
                .onChange((on: boolean) => {
                  if (this.materialUsable()) {
                    this.onMaterial(on);
                  }
                })
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })

            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })

            // 设备等级：只读，不能调
            Row() {
              Text($r('app.string.material_level'))
                .fontSize(14.5)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Text(this.levelRes())
                .fontSize(13.5)
                .fontColor($r('app.color.brand'))
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 4 })

            this.hint($r('app.string.material_level_note'))

            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })

            // 材质厚度：可调，五档
            Row() {
              Text($r('app.string.material_style'))
                .fontSize(14.5)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Row() {
                this.styleItem('ultra_thin')
                this.styleItem('thin')
                this.styleItem('regular')
                this.styleItem('thick')
                this.styleItem('ultra_thick')
              }
              .width(250)
              .padding(3)
              .backgroundColor($r('app.color.chip_bg'))
              .borderRadius(10)
              .opacity(this.materialUsable() ? 1 : 0.4)
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 4 })

            this.hint($r('app.string.material_style_note'))

            Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })

            // 应用级状态（来自 module.json5 的 metadata，运行时回读）
            Row() {
              Text($r('app.string.material_app_state'))
                .fontSize(14.5)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              Text(this.appStateRes())
                .fontSize(13.5)
                .fontColor(this.appState === 'disable'
                  ? $r('app.color.status_error')
                  : $r('app.color.text_secondary'))
            }
            .width('100%')
            .padding({ left: 16, right: 16, top: 12, bottom: 12 })

            if (!this.supported) {
              Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
              this.hint($r('app.string.material_unsupported'))
            } else if (this.appState === 'disable') {
              Divider().color($r('app.color.divider')).margin({ left: 16, right: 16 })
              this.hint($r('app.string.material_disabled_hint'))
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
