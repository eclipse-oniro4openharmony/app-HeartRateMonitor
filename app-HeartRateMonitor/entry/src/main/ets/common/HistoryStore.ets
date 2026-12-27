/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { Reading, parseHistory } from '../logic/Measure';
import { logError } from './Ui';

const KEY: string = 'history';

/** The measurements stay on the watch. */
export class HistoryStore {
  private static prefs?: preferences.Preferences;

  static init(context: common.Context): void {
    try {
      HistoryStore.prefs = preferences.getPreferencesSync(context, { name: 'heartrate' });
    } catch (error) {
      logError('open history', error as Error);
    }
  }

  static read(): Reading[] {
    return parseHistory(HistoryStore.prefs?.getSync(KEY, '[]') as string ?? '[]');
  }

  static write(history: Reading[]): void {
    HistoryStore.prefs?.putSync(KEY, JSON.stringify(history));
    HistoryStore.prefs?.flush().catch((error: Error) => logError('save history', error));
  }
}
