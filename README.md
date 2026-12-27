# app-HeartRateMonitor

Video tutorial of HarmonyOS wearable app development with sensor usage: [link](https://www.youtube.com/watch?v=PEnczSZpKpw&list=PLy7t4z5SYNaT3VUbRGCoNH471N9sSs0uV&index=2).

Demo app is located at `demo` folder.

## Overview

Heart Rate Monitor measures the pulse on watches with OpenHarmony or HarmonyOS. It
follows the pulse for half a minute and shows the average, the lowest and the highest
value, and keeps a history on the watch.

<p>
  <img src="images/start.png" width="220" alt="Start page with the last measurement" />
  <img src="images/measuring.png" width="220" alt="Measuring, with a ring for the remaining time" />
  <img src="images/history.png" width="220" alt="Chart and list of earlier measurements" />
</p>

The screenshots were made with simulated values.

## Features

- **Measurement of 30 seconds**, counted from the first real pulse, with the live value,
  a ring for the time left and a heart that beats along.
- **No made-up results**: a watch that is not worn reports 0 or nonsense. Such values are
  ignored, and without a steady pulse the app says how to wear the watch.
- **History** of the last 60 measurements, as a chart and a list. It never leaves the watch.
- **Permission on demand**: access to the heart rate is requested when a measurement starts.
- For square and round screens of any size.

The app compares the result with the usual resting range of adults, 60 to 100 beats per
minute. That is information and not a diagnosis; the app is no medical device.

## Code

| Path in `app-HeartRateMonitor/entry/src/main/ets` | |
|---|---|
| `logic/Measure.ts` | Rules of a measurement, history and chart, without any system API |
| `common/HeartSensor.ets` | Permission and sensor |
| `common/HistoryStore.ets` | Storage |
| `pages/Index.ets` | All screens |

## Build

The project has two products: `oniro` for OpenHarmony (API 20 or later) and `default` for
HarmonyOS 5.1.

```bash
cd app-HeartRateMonitor
oniro-app sign --product oniro
oniro-app build --product oniro
```

A version tag builds the app and publishes it to the [Oniro App Store](https://store.iparo.app).

## License

Apache License 2.0, see [LICENSE](LICENSE).
