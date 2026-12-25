import { fmtClock } from '../common/Util';

/**
 * 主界面：二维码卡片 + 双倒计时 + 取码/解析/复制。
 * 只负责展示，取码状态机在 Index 里。
 *
 * <p>注意：卡片、按钮、胶囊都<b>没有</b>用 immersive material。官方对 systemMaterial
 * 的生效范围有限制（仅弹窗类 / Slider / Toggle / Select，以及 Navigation 标题栏与
 * BarPosition.End 的底部 TabBar），这些位置设了也不会显示，所以这里保持纯色配色，
 * 材质只在底部页签栏那一处使用。详见 common/Material.ets 的说明。
 */
@Component
export struct HomeView {
  @Prop qrImage: string = '';
  /** idle | loading | ready | expired | error | unset */
  @Prop @Watch('onQrStateChanged') qrState: string = 'idle';
  @Prop ttlLeft: number = 0;
  @Prop nextLeft: number = 0;
  @Prop autoOn: boolean = false;
  @Prop qrText: string = '';
  @Prop parseBusy: boolean = false;
  @Prop detail: string = '';

  onFetch: () => void = () => {
  };
  onParse: () => void = () => {
  };
  onCopy: () => void = () => {
  };
  onOpenSettings: () => void = () => {
  };

  /** 取码状态切换时卡片的缩放/透明度，由 onQrStateChanged 驱动。 */
  @State private cardScale: number = 1;
  @State private cardAlpha: number = 1;

  /** 数字翻牌：mm:ss 里每位单独走官方 NumericTextTransition。 */
  private numTransition: NumericTextTransition =
    new NumericTextTransition({ flipDirection: FlipDirection.DOWN, enableBlur: true });

  /**
   * 取码状态一变，卡片先缩一点、淡一点，再弹回原状。
   *
   * <p>用 animateTo 显式跑一段属性动画，而不是依赖 if/else 分支的 transition：
   * 分支切换时新旧节点的生命周期由框架决定，过渡起点不好控；显式动画起点确定，
   * 也不会因为取码失败重试而叠加。
   */
  private onQrStateChanged(): void {
    this.cardScale = 0.94;
    this.cardAlpha = 0;
    animateTo({ duration: 260, curve: Curve.FastOutSlowIn }, () => {
      this.cardScale = 1;
      this.cardAlpha = 1;
    });
  }

  private titleRes(): Resource {
    if (this.qrState === 'loading') {
      return $r('app.string.state_loading_title');
    }
    if (this.qrState === 'expired') {
      return $r('app.string.state_expired_title');
    }
    if (this.qrState === 'error') {
      return $r('app.string.state_offline_title');
    }
    if (this.qrState === 'unset') {
      return $r('app.string.state_unset_title');
    }
    return $r('app.string.state_idle_title');
  }

  private detailRes(): Resource {
    if (this.qrState === 'loading') {
      return $r('app.string.state_loading_detail');
    }
    if (this.qrState === 'expired') {
      return $r('app.string.state_expired_detail');
    }
    if (this.qrState === 'error') {
      return $r('app.string.state_offline_detail');
    }
    if (this.qrState === 'unset') {
      return $r('app.string.state_unset_detail');
    }
    return $r('app.string.state_idle_detail');
  }

  /**
   * 单个数字位。pad 为 true 时补前导 0——翻牌只认正整数，
   * "05" 这种带前缀的字符串不会触发动画，所以 0 单独用静态文本占位。
   */
  @Builder
  flipNumber(value: number, pad: boolean) {
    Row() {
      if (pad && value < 10) {
        Text('0')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      }
      Text('' + Math.max(0, Math.floor(value)))
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
        .contentTransition(this.numTransition)
    }
    .alignItems(VerticalAlign.Center)
  }

  /** 倒计时胶囊：标签 + 翻牌时钟。超过一小时退回普通 mm:ss 字符串（不翻牌）。 */
  @Builder
  countdownChip(label: Resource, seconds: number) {
    Row({ space: 5 }) {
      Text(label)
        .fontSize(12)
        .fontColor($r('app.color.text_secondary'))
      if (seconds >= 3600) {
        Text(fmtClock(seconds))
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
      } else {
        this.flipNumber(Math.floor(seconds / 60), true)
        Text(':')
          .fontSize(12)
          .fontColor($r('app.color.text_secondary'))
        this.flipNumber(seconds % 60, true)
      }
    }
    .alignItems(VerticalAlign.Center)
    .padding({ left: 12, right: 12, top: 6, bottom: 6 })
    .backgroundColor($r('app.color.chip_bg'))
    .borderRadius(999)
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        // ---- 二维码卡片 ----
        Stack() {
          if (this.qrState === 'ready' && this.qrImage.length > 0) {
            Stack() {
              Image(this.qrImage)
                .width('100%')
                .aspectRatio(1)
                .objectFit(ImageFit.Contain)
                .borderRadius(16)
            }
            .width('100%')
            .backgroundColor(Color.White)
            .borderRadius(20)
            .padding(10)
          } else {
            Column({ space: 10 }) {
              if (this.qrState === 'loading') {
                LoadingProgress()
                  .width(46)
                  .height(46)
                  .color($r('app.color.brand'))
              } else {
                /*
                 * 中心图标用系统内置符号（sys.symbol.qrcode）：跟着系统字体与渲染策略走、
                 * 深浅色自动适配，还自带符号出现动效，不用再维护一份矢量图。
                 */
                SymbolGlyph($r('sys.symbol.qrcode'))
                  .fontSize(54)
                  .fontColor([$r('app.color.text_secondary')])
                  .opacity(0.45)
                  .symbolEffect(new AppearSymbolEffect(), true)
              }
              Text(this.titleRes())
                .fontSize(16)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
              Text(this.detail.length > 0 ? this.detail : this.detailRes())
                .fontSize(12.5)
                .fontColor($r('app.color.text_secondary'))
                .textAlign(TextAlign.Center)
                .padding({ left: 18, right: 18 })
                .lineHeight(19)
              if (this.qrState === 'unset') {
                Button($r('app.string.tab_settings'))
                  .fontSize(13)
                  .height(36)
                  .backgroundColor($r('app.color.brand_tonal'))
                  .fontColor($r('app.color.brand'))
                  .onClick(() => this.onOpenSettings())
              }
            }
            .width('100%')
            .aspectRatio(1)
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .backgroundColor($r('app.color.card'))
        .borderRadius(24)
        .padding(14)
        .scale({ x: this.cardScale, y: this.cardScale })
        .opacity(this.cardAlpha)

        // ---- 操作 ----
        Row({ space: 12 }) {
          Button(this.qrState === 'ready'
            ? $r('app.string.action_refetch')
            : $r('app.string.action_fetch'))
            .layoutWeight(1)
            .height(48)
            .fontSize(15)
            .backgroundColor($r('app.color.brand'))
            .fontColor($r('app.color.on_brand'))
            .onClick(() => this.onFetch())
          Button(this.parseBusy ? $r('app.string.state_loading_title') : $r('app.string.action_parse'))
            .layoutWeight(1)
            .height(48)
            .fontSize(15)
            .backgroundColor(this.qrState === 'ready' ? $r('app.color.brand_tonal') : Color.White)
            .fontColor($r('app.color.brand'))
            .enabled(this.qrState === 'ready' && !this.parseBusy)
            .onClick(() => this.onParse())
        }
        .width('100%')

        // ---- 倒计时 ----
        if ((this.qrState === 'ready' && this.ttlLeft > 0) || (this.autoOn && this.nextLeft > 0)) {
          Row({ space: 8 }) {
            if (this.qrState === 'ready' && this.ttlLeft > 0) {
              this.countdownChip($r('app.string.qr_expire_in'), this.ttlLeft)
            }
            if (this.autoOn && this.nextLeft > 0) {
              this.countdownChip($r('app.string.qr_next_in'), this.nextLeft)
            }
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .height(30)
        }

        // ---- 解析结果 ----
        if (this.qrText.length > 0) {
          Column({ space: 8 }) {
            Row() {
              Text($r('app.string.result_title'))
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
                .layoutWeight(1)
              SymbolGlyph($r('sys.symbol.ohos_lock'))
                .fontSize(14)
                .fontColor([$r('app.color.text_secondary')])
                .opacity(0.7)
            }
            .width('100%')

            Text(this.qrText)
              .fontSize(14.5)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .copyOption(CopyOptions.LocalDevice)
              .lineHeight(21)

            Row() {
              Button($r('app.string.action_copy'))
                .height(34)
                .fontSize(13)
                .backgroundColor($r('app.color.chip_bg'))
                .fontColor($r('app.color.text_primary'))
                .onClick(() => this.onCopy())
            }
            .width('100%')
            .justifyContent(FlexAlign.End)
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.card'))
          .borderRadius(18)
          .alignItems(HorizontalAlign.Start)
        }

        if (this.qrState === 'ready' && this.ttlLeft > 0) {
          Text($r('app.string.expire_hint'))
            .fontSize(11.5)
            .fontColor($r('app.color.text_secondary'))
            .opacity(0.8)
        }
      }
        .width('100%')
        .padding({ left: 16, right: 16, top: 4, bottom: 20 })
    }
      .scrollBar(BarState.Off)
      .width('100%')
      .height('100%')
  }
}
