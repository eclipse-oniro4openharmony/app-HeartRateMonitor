/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { common } from '@kit.AbilityKit';
import { display, window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';

/** Sizes are written for a 160 vp wide square screen and scaled with u(), so that every watch gets the same layout. */
export class Ui {
  static readonly TEXT: string = '#FFFFFF';
  static readonly DIM: string = '#B4BAC4';
  static readonly RED: string = '#FF3847';
  static readonly TILE: string = '#26FFFFFF';
  static readonly BLUE: string = '#5DB4FF';
  static readonly GREEN: string = '#5BD27A';
  static readonly ORANGE: string = '#FFB03A';
  static unit: number = 1;
  static round: boolean = false;

  static init(): void {
    const screen: display.Display = display.getDefaultDisplaySync();
    Ui.round = screen.screenShape === display.ScreenShape.ROUND;
    // The square inside a round screen is narrower than the screen.
    Ui.unit = Math.min(screen.width, screen.height) / screen.densityPixels / 160 * (Ui.round ? 0.82 : 1);
  }
}

export function u(length: number): number {
  return length * Ui.unit;
}

export function logError(what: string, error: Error): void {
  hilog.error(0x0000, 'HeartRate', '%{public}s: %{public}s', what, error?.message ?? JSON.stringify(error));
}

/** Nobody touches the screen while measuring, so it would go dark. */
export function keepScreenOn(context: common.Context, on: boolean): void {
  window.getLastWindow(context).then((w: window.Window) => w.setWindowKeepScreenOn(on))
    .catch((error: Error) => logError('keep screen on', error));
}

@Component
export struct PillButton {
  @Prop text: ResourceStr = '';
  @Prop color: ResourceColor = Ui.TILE;
  press: () => void = () => {};

  build() {
    Text(this.text)
      .fontSize(u(14))
      .fontWeight(FontWeight.Medium)
      .fontColor(Ui.TEXT)
      .textAlign(TextAlign.Center)
      .width(u(116))
      .height(u(36))
      .borderRadius(u(18))
      .backgroundColor(this.color)
      .accessibilityRole(AccessibilityRoleType.BUTTON)
      .onClick(() => this.press())
  }
}

@Component
export struct Hint {
  @Prop text: ResourceStr = '';
  @Prop letters: number = 12;

  build() {
    Text(this.text)
      .fontSize(u(this.letters))
      .fontColor(Ui.DIM)
      .textAlign(TextAlign.Center)
      .width('84%')
  }
}
