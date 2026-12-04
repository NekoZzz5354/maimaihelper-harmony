import { ServiceItem, StatusSnapshot, stateColor } from '../common/Status';
import { fmtTime } from '../common/Util';

/** 服务器状态页：概况 + 逐项服务。数据来自 isMaiDown 的公开接口。 */
@Component
export struct StatusView {
  @Prop snapshot: StatusSnapshot = new StatusSnapshot();
  /** idle | loading | ready | error */
  @Prop state: string = 'idle';
  @Prop message: string = '';

  onReload: () => void = () => {
  };

  private verdictColor(): Resource {
    const v = this.snapshot.verdict;
    if (v === 'ok' || v === 'normal') {
      return $r('app.color.status_ok');
    }
    if (v === 'down' || v === 'error') {
      return $r('app.color.status_error');
    }
    if (v === 'partial' || v === 'warn') {
      return $r('app.color.status_warn');
    }
    return $r('app.color.text_secondary');
  }

  @Builder
  metric(label: ResourceStr, value: string) {
    Column({ space: 4 }) {
      Text(label)
        .fontSize(11.5)
        .fontColor($r('app.color.text_secondary'))
      Text(value)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        if (this.state === 'loading' && this.snapshot.services.length === 0) {
          Column({ space: 12 }) {
            LoadingProgress().width(40).height(40).color($r('app.color.brand'))
            Text($r('app.string.status_loading'))
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
          }
          .width('100%')
          .height(220)
          .justifyContent(FlexAlign.Center)
        } else if (this.state === 'error' && this.snapshot.services.length === 0) {
          Column({ space: 12 }) {
            Text($r('app.string.status_error'))
              .fontSize(15)
              .fontColor($r('app.color.text_primary'))
            if (this.message.length > 0) {
              Text(this.message)
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
                .textAlign(TextAlign.Center)
                .padding({ left: 24, right: 24 })
            }
            Button($r('app.string.status_retry'))
              .height(38)
              .fontSize(14)
              .backgroundColor($r('app.color.brand_tonal'))
              .fontColor($r('app.color.brand'))
              .onClick(() => this.onReload())
          }
          .width('100%')
          .height(220)
          .justifyContent(FlexAlign.Center)
        } else {
          // ---- 概况 ----
          Column({ space: 10 }) {
            Row({ space: 8 }) {
              Circle()
                .width(9)
                .height(9)
                .fill(this.verdictColor())
              Text(this.snapshot.verdictText.length > 0
                ? this.snapshot.verdictText
                : $r('app.string.status_title'))
                .fontSize(17)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
                .layoutWeight(1)
              if (this.state === 'loading') {
                LoadingProgress().width(18).height(18).color($r('app.color.brand'))
              }
            }
            .width('100%')

            if (this.snapshot.summary.length > 0) {
              Text(this.snapshot.summary)
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
                .lineHeight(20)
                .width('100%')
            }

            if (this.snapshot.broadcast.length > 0) {
              Text(this.snapshot.broadcast)
                .fontSize(12.5)
                .fontColor($r('app.color.status_warn'))
                .lineHeight(19)
                .width('100%')
                .padding(10)
                .backgroundColor($r('app.color.card_alt'))
                .borderRadius(10)
            }

            Divider().color($r('app.color.divider')).margin({ top: 4, bottom: 4 })

            Row({ space: 8 }) {
              this.metric($r('app.string.status_latency'),
                this.snapshot.currentMs > 0 ? this.snapshot.currentMs + ' ms' : '—')
              this.metric($r('app.string.status_summary'),
                this.snapshot.normalCount + ' / ' + this.snapshot.anomalyCount)
            }
            .width('100%')

            Row() {
              Text($r('app.string.status_updated',
                this.snapshot.updatedAt > 0 ? fmtTime(this.snapshot.updatedAt) : '—'))
                .fontSize(11)
                .fontColor($r('app.color.text_secondary'))
                .layoutWeight(1)
              Text($r('app.string.status_source'))
                .fontSize(11)
                .fontColor($r('app.color.text_secondary'))
                .opacity(0.7)
            }
            .width('100%')
          }
          .width('100%')
          .padding(16)
          .backgroundColor($r('app.color.card'))
          .borderRadius(22)
          .alignItems(HorizontalAlign.Start)

          // ---- 服务列表 ----
          if (this.snapshot.services.length > 0) {
            Column() {
              Text($r('app.string.status_services'))
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
                .width('100%')
                .padding({ left: 4, bottom: 8 })

              Column() {
                ForEach(this.snapshot.services, (item: ServiceItem, index: number) => {
                  Row({ space: 10 }) {
                    Circle()
                      .width(8)
                      .height(8)
                      .fill(stateColor(item.state))
                    Column({ space: 2 }) {
                      Text(item.name.length > 0 ? item.name : item.key)
                        .fontSize(14.5)
                        .fontColor($r('app.color.text_primary'))
                      if (item.duration.length > 0) {
                        Text(item.duration)
                          .fontSize(11)
                          .fontColor($r('app.color.text_secondary'))
                      }
                    }
                    .layoutWeight(1)
                    .alignItems(HorizontalAlign.Start)

                    Text(item.stateText.length > 0 ? item.stateText : item.state)
                      .fontSize(12)
                      .fontColor(stateColor(item.state))
                    if (item.latency >= 0) {
                      Text(item.latency + 'ms')
                        .fontSize(11)
                        .fontColor($r('app.color.text_secondary'))
                    }
                  }
                  .width('100%')
                  .padding({ left: 16, right: 16, top: 13, bottom: 13 })

                  if (index < this.snapshot.services.length - 1) {
                    Divider()
                      .color($r('app.color.divider'))
                      .margin({ left: 34 })
                  }
                }, (item: ServiceItem) => item.key + item.name)
              }
              .width('100%')
              .backgroundColor($r('app.color.card'))
              .borderRadius(18)
            }
            .width('100%')
          }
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
