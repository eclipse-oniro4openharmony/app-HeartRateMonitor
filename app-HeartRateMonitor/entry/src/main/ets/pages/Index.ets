/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { common } from '@kit.AbilityKit';
import { HeartSensor } from '../common/HeartSensor';
import { HistoryStore } from '../common/HistoryStore';
import { Hint, PillButton, Ui, keepScreenOn, logError, u } from '../common/Ui';
import { Bar, Measurement, Reading, Zone, bars, remember, whenText, zoneOf } from '../logic/Measure';

type Screen = 'home' | 'measuring' | 'result' | 'problem';

const TICK_MS: number = 250;

/** A component and not a builder: a builder would keep showing the value it was first called with. */
@Component
struct BpmText {
  @Prop bpm: number = 0;
  @Prop letters: number = 30;

  build() {
    Row({ space: u(4) }) {
      Text(this.bpm > 0 ? `${this.bpm}` : '--').fontSize(u(this.letters)).fontWeight(FontWeight.Medium)
        .fontColor(Ui.TEXT)
      Text($r('app.string.bpm')).fontSize(u(13)).fontColor(Ui.DIM).margin({ bottom: u(this.letters * 0.15) })
    }
    .alignItems(VerticalAlign.Bottom)
  }
}

@Entry
@Component
struct Index {
  @State screen: Screen = 'home';
  @State history: Reading[] = [];
  @State bpm: number = 0;
  @State progress: number = 0;
  @State left: number = 30;
  @State big: boolean = false;
  @State problem: ResourceStr = '';
  private sensor: HeartSensor = new HeartSensor();
  private measurement: Measurement | null = null;
  private timer: number = -1;
  private beat: number = -1;
  /** Counts the starts, so that an answer to an old question about the permission starts nothing. */
  private turn: number = 0;

  aboutToAppear(): void {
    this.history = HistoryStore.read();
  }

  onPageHide(): void {
    // The permission dialog hides the page as well, before there is a measurement to stop.
    if (this.measurement !== null) {
      this.cancel();
    }
  }

  onBackPress(): boolean {
    if (this.screen === 'home') {
      return false;
    }
    this.cancel();
    return true;
  }

  private context(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  private async start(): Promise<void> {
    const turn: number = ++this.turn;
    this.bpm = 0;
    this.progress = 0;
    this.left = 30;
    this.screen = 'measuring';
    const allowed: boolean = await this.sensor.allowed(this.context());
    if (turn !== this.turn) {
      return;
    }
    if (!allowed) {
      this.fail($r('app.string.problem_permission'));
      return;
    }
    this.measurement = new Measurement(Date.now());
    if (!this.sensor.start((bpm: number) => this.measurement?.add(bpm, Date.now()))) {
      this.fail($r('app.string.problem_sensor'));
      return;
    }
    keepScreenOn(this.context(), true);
    this.timer = setInterval(() => this.update(), TICK_MS);
    this.pulsate();
  }

  private update(): void {
    const m: Measurement | null = this.measurement;
    if (m === null) {
      return;
    }
    const now: number = Date.now();
    m.tick(now);
    this.bpm = m.last;
    this.progress = m.progress(now);
    this.left = m.secondsLeft(now);
    if (m.phase === 'done') {
      this.history = remember(this.history, m.result());
      HistoryStore.write(this.history);
      this.stop();
      this.screen = 'result';
    } else if (m.phase === 'failed') {
      this.fail($r('app.string.problem_no_pulse'));
    }
  }

  /** The heart on the screen beats at the measured rate. */
  private pulsate(): void {
    this.big = this.bpm > 0 && !this.big;
    this.beat = setTimeout(() => this.pulsate(), this.bpm > 0 ? 30000 / this.bpm : 400);
  }

  private fail(problem: ResourceStr): void {
    this.stop();
    this.problem = problem;
    this.screen = 'problem';
  }

  private cancel(): void {
    this.stop();
    this.screen = 'home';
  }

  private stop(): void {
    this.turn++;
    clearInterval(this.timer);
    clearTimeout(this.beat);
    this.big = false;
    if (this.measurement !== null) {
      this.sensor.stop();
      this.measurement = null;
      keepScreenOn(this.context(), false);
    }
  }

  private zoneText(zone: Zone): Resource {
    return zone === 'below' ? $r('app.string.zone_below') : zone === 'usual' ? $r('app.string.zone_usual') :
      $r('app.string.zone_above');
  }

  private zoneColor(bpm: number): string {
    const zone: Zone = zoneOf(bpm);
    return zone === 'below' ? Ui.BLUE : zone === 'usual' ? Ui.GREEN : Ui.ORANGE;
  }

  @Builder
  heart(size: number) {
    Image($r('app.media.heart'))
      .width(u(size))
      .height(u(size))
      .interpolation(ImageInterpolation.None)
      .scale(this.big ? { x: 1.15, y: 1.15 } : { x: 1, y: 1 })
      .animation({ duration: 140, curve: Curve.EaseOut })
  }

  @Builder
  home() {
    List({ space: u(8) }) {
      ListItem() {
        Column({ space: u(6) }) {
          this.heart(54)
          if (this.history.length > 0) {
            BpmText({ bpm: this.history[0].bpm, letters: 30 })
            Text(whenText(this.history[0].at, Date.now())).fontSize(u(11.5)).fontColor(Ui.DIM)
          } else {
            Hint({ text: $r('app.string.how_to') })
          }
        }
      }
      ListItem() {
        PillButton({ text: $r('app.string.measure'), color: Ui.RED, press: () => {
          this.start().catch((error: Error) => logError('start', error));
        } })
      }
      if (this.history.length > 1) {
        ListItem() {
          this.chart(bars(this.history, 12))
        }
        ForEach(this.history.slice(0, 20), (r: Reading) => {
          ListItem() {
            Row() {
              Circle().width(u(7)).height(u(7)).fill(this.zoneColor(r.bpm))
              Text(`${r.bpm}`).fontSize(u(14)).fontColor(Ui.TEXT).margin({ left: u(7) })
              Text(`${r.min}–${r.max}`).fontSize(u(10.5)).fontColor(Ui.DIM).margin({ left: u(7) }).layoutWeight(1)
              Text(whenText(r.at, Date.now())).fontSize(u(10.5)).fontColor(Ui.DIM)
            }
            .width('86%')
            .height(u(24))
          }
        }, (r: Reading) => `${r.at}`)
      }
      ListItem() {
        Hint({ text: $r('app.string.disclaimer'), letters: 10.5 })
      }
    }
    .alignListItem(ListItemAlign.Center)
    .contentStartOffset(u(Ui.round ? 18 : 10))
    .contentEndOffset(u(Ui.round ? 40 : 12))
    .scrollBar(BarState.Off)
    .defaultFocus(true)
    .width('100%')
    .height('100%')
  }

  @Builder
  chart(list: Bar[]) {
    Row({ space: u(4) }) {
      ForEach(list, (b: Bar) => {
        Column() {
          Column()
            .width('100%')
            .height(`${Math.round(b.part * 100)}%`)
            .borderRadius(u(3))
            .backgroundColor(this.zoneColor(b.bpm))
        }
        .justifyContent(FlexAlign.End)
        .constraintSize({ maxWidth: u(12) })
        .layoutWeight(1)
        .height('100%')
      }, (b: Bar) => `${b.key}/${b.part}`)
    }
    .justifyContent(FlexAlign.Center)
    .width('86%')
    .height(u(48))
    .padding({ left: u(10), right: u(10), top: u(8), bottom: u(8) })
    .borderRadius(u(14))
    .backgroundColor(Ui.TILE)
  }

  @Builder
  measuring() {
    Stack() {
      Progress({ value: this.progress * 100, total: 100, type: ProgressType.Ring })
        .width(u(Ui.round ? 176 : 150))
        .height(u(Ui.round ? 176 : 150))
        .color(Ui.RED)
        .backgroundColor(Ui.TILE)
        .style({ strokeWidth: u(6) })
      Column({ space: u(3) }) {
        this.heart(34)
        BpmText({ bpm: this.bpm, letters: 34 })
        Text(this.bpm > 0 ? $r('app.string.seconds', this.left) : $r('app.string.searching'))
          .fontSize(u(11.5)).fontColor(Ui.DIM).textAlign(TextAlign.Center).width(u(104))
        Text($r('app.string.cancel')).fontSize(u(12.5)).fontColor(Ui.TEXT)
          .padding({ left: u(14), right: u(14), top: u(5), bottom: u(5) })
          .borderRadius(u(14)).backgroundColor(Ui.TILE)
          .accessibilityRole(AccessibilityRoleType.BUTTON)
          .onClick(() => this.cancel())
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  result(r: Reading) {
    Column({ space: u(4) }) {
      BpmText({ bpm: r.bpm, letters: 42 })
      Text($r('app.string.range', r.min, r.max)).fontSize(u(12)).fontColor(Ui.DIM)
      Text(this.zoneText(zoneOf(r.bpm))).fontSize(u(12.5)).fontColor(this.zoneColor(r.bpm))
        .textAlign(TextAlign.Center).width('82%')
      PillButton({ text: $r('app.string.done'), press: () => this.cancel() })
        .margin({ top: u(6) })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  @Builder
  trouble() {
    Column({ space: u(8) }) {
      Hint({ text: this.problem })
      PillButton({ text: $r('app.string.again'), color: Ui.RED, press: () => {
        this.start().catch((error: Error) => logError('start', error));
      } })
      PillButton({ text: $r('app.string.back'), press: () => this.cancel() })
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height('100%')
  }

  build() {
    Stack() {
      if (this.screen === 'measuring') {
        this.measuring()
      } else if (this.screen === 'result' && this.history.length > 0) {
        this.result(this.history[0])
      } else if (this.screen === 'problem') {
        this.trouble()
      } else {
        this.home()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Color.Black)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((event: GestureEvent) => {
      // An angle of 0 is a finger that moves to the right.
      if (Math.abs(event.angle) < 45 && !this.onBackPress()) {
        this.context().moveAbilityToBackground().catch((error: Error) => logError('leave', error));
      }
    }))
  }
}
