/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { abilityAccessCtrl, common, Permissions } from '@kit.AbilityKit';
import { sensor } from '@kit.SensorServiceKit';
import { logError } from './Ui';

const PERMISSION: Permissions = 'ohos.permission.READ_HEALTH_DATA';
const EVERY_SECOND_NS: number = 1000000000;

export class HeartSensor {
  private report: (bpm: number) => void = () => {};
  private listener = (data: sensor.HeartRateResponse): void => this.report(data.heartRate);

  /** Asks the user the first time; later it only tells what they chose. */
  async allowed(context: common.UIAbilityContext): Promise<boolean> {
    try {
      const answer = await abilityAccessCtrl.createAtManager().requestPermissionsFromUser(context, [PERMISSION]);
      return answer.authResults[0] === abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED;
    } catch (error) {
      logError('permission', error as Error);
      return false;
    }
  }

  /** Returns false when the device has no such sensor. */
  start(report: (bpm: number) => void): boolean {
    this.report = report;
    try {
      sensor.on(sensor.SensorId.HEART_RATE, this.listener, { interval: EVERY_SECOND_NS });
      return true;
    } catch (error) {
      logError('sensor on', error as Error);
      return false;
    }
  }

  stop(): void {
    try {
      sensor.off(sensor.SensorId.HEART_RATE, this.listener);
    } catch (error) {
      logError('sensor off', error as Error);
    }
  }
}
