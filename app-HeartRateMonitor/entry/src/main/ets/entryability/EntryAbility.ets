/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { UIAbility } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { HistoryStore } from '../common/HistoryStore';
import { Ui, logError } from '../common/Ui';

export default class EntryAbility extends UIAbility {
  onWindowStageCreate(stage: window.WindowStage): void {
    Ui.init();
    HistoryStore.init(this.context);
    stage.loadContent('pages/Index').then(() => {
      stage.getMainWindowSync().setWindowBackgroundColor('#000000');
    }).catch((error: Error) => logError('load page', error));
  }
}
