/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

/** One finished measurement. */
export interface Reading {
  /** Epoch ms. */
  at: number;
  bpm: number;
  min: number;
  max: number;
}

export type Phase = 'searching' | 'measuring' | 'done' | 'failed';

/** Without a pulse for this long, the watch is most likely not on a wrist. */
export const PATIENCE_MS: number = 25000;
/** How long the pulse is followed once it was found. */
export const MEASURE_MS: number = 30000;
/** Fewer values than this say little about half a minute. */
const ENOUGH: number = 5;
const KEEP: number = 60;

/** A watch that lies on a table reports 0 or nonsense. */
export function believable(bpm: number): boolean {
  return bpm >= 30 && bpm <= 230;
}

/**
 * A measurement: it waits for the first believable value and then follows the pulse for half a minute.
 * It does not look at the clock itself; the page calls tick() with the time.
 */
export class Measurement {
  phase: Phase = 'searching';
  last: number = 0;
  private values: number[] = [];
  private first: number = 0;
  private latest: number = 0;

  constructor(private readonly begun: number) {
  }

  add(bpm: number, now: number): void {
    if (!believable(bpm) || this.phase === 'done' || this.phase === 'failed') {
      return;
    }
    if (this.phase === 'searching') {
      this.phase = 'measuring';
      this.first = now;
    }
    this.latest = now;
    this.last = Math.round(bpm);
    this.values.push(bpm);
  }

  tick(now: number): void {
    if (this.phase === 'searching' && now - this.begun >= PATIENCE_MS) {
      this.phase = 'failed';
    } else if (this.phase === 'measuring') {
      if (now - this.latest >= PATIENCE_MS) {
        this.phase = 'failed';
      } else if (now - this.first >= MEASURE_MS) {
        this.phase = this.values.length >= ENOUGH ? 'done' : 'failed';
      }
    }
  }

  /** 0 to 1. */
  progress(now: number): number {
    return this.phase === 'searching' ? 0 : Math.min(1, Math.max(0, (now - this.first) / MEASURE_MS));
  }

  secondsLeft(now: number): number {
    return Math.ceil((1 - this.progress(now)) * MEASURE_MS / 1000);
  }

  result(): Reading {
    const sum: number = this.values.reduce((a: number, b: number) => a + b, 0);
    return {
      at: this.latest, bpm: Math.round(sum / this.values.length),
      min: Math.round(Math.min(...this.values)), max: Math.round(Math.max(...this.values))
    };
  }
}

export type Zone = 'below' | 'usual' | 'above';

/** The usual range of an adult at rest is 60 to 100. A value outside of it is no diagnosis: athletes are often below. */
export function zoneOf(bpm: number): Zone {
  return bpm < 60 ? 'below' : bpm <= 100 ? 'usual' : 'above';
}

/** Newest first. */
export function remember(history: Reading[], reading: Reading): Reading[] {
  return [reading].concat(history).slice(0, KEEP);
}

export function parseHistory(json: string): Reading[] {
  try {
    const list: Reading[] = JSON.parse(json) as Reading[];
    return Array.isArray(list) ? list.filter((r: Reading) => r !== null && believable(r.bpm) && r.at > 0) : [];
  } catch (error) {
    return [];
  }
}

export interface Bar {
  key: number;
  bpm: number;
  /** 0 to 1 between the lowest and the highest bar, never quite 0 so that it stays visible. */
  part: number;
}

/** The last measurements for the chart, oldest first. */
export function bars(history: Reading[], count: number): Bar[] {
  const shown: Reading[] = history.slice(0, count).reverse();
  const values: number[] = shown.map((r: Reading) => r.bpm);
  const low: number = Math.min(...values);
  const span: number = Math.max(20, Math.max(...values) - low);
  return shown.map((r: Reading): Bar => ({ key: r.at, bpm: r.bpm, part: 0.25 + 0.75 * (r.bpm - low) / span }));
}

function two(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

/** The time for today, the date and time for earlier. */
export function whenText(at: number, now: number): string {
  const d: Date = new Date(at);
  const time: string = `${two(d.getHours())}:${two(d.getMinutes())}`;
  return d.toDateString() === new Date(now).toDateString() ? time : `${d.getDate()}/${d.getMonth() + 1} ${time}`;
}
