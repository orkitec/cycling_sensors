# cycling_sensors

[![pub package](https://img.shields.io/pub/v/cycling_sensors.svg)](https://pub.dev/packages/cycling_sensors)
[![License: BSD-3-Clause](https://img.shields.io/badge/license-BSD--3--Clause-blue.svg)](LICENSE)

Bluetooth LE cycling sensors in pure Dart: heart rate straps, speed and
cadence sensors, power meters and their battery level, turned from the bytes
of a notification into the figures a ride shows.

It parses, it does not connect. Use it with whichever Bluetooth plugin you
already have (`flutter_blue_plus`, `universal_ble`, `flutter_reactive_ble`,
…): hand in a notification's bytes, get values back. No Flutter dependency,
no platform code, so it also runs on a server or in a test.

```dart
final heart = parseHeartRateMeasurement(bytes);  // 72 bpm, RR intervals …
final level = parseBatteryLevel(bytes);          // 55 (%)

final csc = CscTracker();                        // one per sensor
final update = csc.add(bytes, at: DateTime.now(), wheelCircumferenceM: 2.105);
update?.speedMps;   // 8.4
update?.cadenceRpm; // 88
```

## Why this package

Reading a sensor's packet is the easy part. A speed and cadence sensor does
not send a speed or a cadence, it sends counters, and the figure comes from
the difference between two packets. That is where it goes wrong: a counter
that wraps shows a spike, a crank that stops keeps its last cadence on
screen through a whole descent, and the first pedal stroke after a coast
jumps to nonsense because the sensor's clock wrapped while the rider
freewheeled. This package does that arithmetic, tested packet by packet in
the layout the Bluetooth specification gives, so an app does not have to
learn it the hard way.

It was written for [Velorki](https://velorki.com), the open-source bike
route planner and ride recorder, where it reads riders' Bluetooth sensors,
and was split out so other apps can use the same code. It deliberately
leaves the radio alone: Bluetooth plugins come and go, and the sensor
packets don't change.

The blog post [Heart rate, cadence and power from BLE sensors in
Flutter](https://velorki.com/blog/flutter-bluetooth-cycling-sensors) walks
through the cases this handles, with a `flutter_blue_plus` example.

## What it reads

| Service | Characteristic | Gives you |
|---|---|---|
| Heart Rate `180D` | Heart Rate Measurement `2A37` | `bpm`, skin `contact`, `energyExpendedKj`, `rrIntervals` (1/1024 s) |
| Cycling Speed and Cadence `1816` | CSC Measurement `2A5B` | speed and cadence, through `CscTracker` |
| Cycling Power `1818` | Cycling Power Measurement `2A63` | power, and cadence from the crank counters, through `CyclingPowerTracker` |
| Battery `180F` | Battery Level `2A19` | percent |

The UUIDs are exported in their 16-bit form (`heartRateServiceUuid`,
`cscMeasurementUuid`, …) to filter a scan or pick a characteristic.
`fullBleUuid` turns one into the 128-bit form most plugins want, and
`shortBleUuid` turns what a plugin reports back into the 16-bit one.

It reads the standard Bluetooth SIG profiles, which most current straps,
speed and cadence sensors and power meters speak. A sensor whose packets it
gets wrong is a bug: please open an issue with the bytes it sent.

## What the trackers handle

A speed and cadence sensor sends cumulative revolution counters and the
time of the last revolution, on a 1/1024 s clock that wraps every 64
seconds. The trackers turn those into figures:

- Counters and the event clock wrap, and are differenced in their own width.
- A wheel that stands still is reported as zero once, after three seconds
  without a new revolution.
- A crank that stops turning is reported as zero after five seconds, and the
  zero is repeated every four while the sensor keeps sending, so coasting
  counts in an average cadence.
- The first turn after a coast is only a new baseline: its event time spans
  the whole coast, and after 60 s the clock may have wrapped.
- A power meter that sends crank counters gives a cadence too.

Keep one tracker per connected sensor, feed it every packet in order, and
make a new one after a disconnect: counters across a gap in the link
measure nothing.

## With a Bluetooth plugin

Subscribe to the measurement characteristic and pass each notification on.
With `universal_ble`, for example:

```dart
final tracker = CyclingPowerTracker();
final service = fullBleUuid(cyclingPowerServiceUuid);
final measurement = fullBleUuid(cyclingPowerMeasurementUuid);
await UniversalBle.subscribeNotifications(deviceId, service, measurement);
UniversalBle.characteristicValueStream(deviceId, measurement).listen((bytes) {
  final update = tracker.add(bytes, at: DateTime.now());
  if (update != null) print('${update.powerW} W');
});
```

Battery Level has to be read (notifying it is optional for a sensor), so
read it on connecting and now and then after that.

Plugins that want 128-bit UUIDs get them from `fullBleUuid`.

## Not covered

Smart trainers (FTMS), running pods, radars, lights and medical devices, and
ANT+. From a power meter: pedal balance, torque, and wheel data.

## Licence

BSD-3-Clause.
