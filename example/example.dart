// Packets as a strap, a speed and cadence sensor and a power meter send
// them, turned into figures. In an app the bytes come from your Bluetooth
// plugin's notification stream instead of these lists.
//
// ignore_for_file: avoid_print

import 'package:cycling_sensors/cycling_sensors.dart';

void main() {
  // Heart Rate Measurement: 8-bit rate, contact detected, one RR interval.
  final heart = parseHeartRateMeasurement([0x16, 72, 0x55, 0x03])!;
  print(
    '${heart.bpm} bpm, contact ${heart.contact.name}, '
    'RR ${heart.rrDurations.map((d) => d.inMilliseconds)} ms',
  );

  // Battery Level, read from the Battery service.
  print('battery ${parseBatteryLevel([55])} %');

  // Speed and cadence: a tracker per sensor, fed every packet in order.
  final csc = CscTracker();
  final start = DateTime.utc(2026, 12, 15, 9);
  // Wheel revolutions (uint32) and event time (uint16, 1/1024 s).
  csc.add(
    [0x01, 100, 0, 0, 0, 0x00, 0x00],
    at: start,
    wheelCircumferenceM: 2.105,
  );
  final update = csc.add(
    [0x01, 104, 0, 0, 0, 0x00, 0x04],
    at: start.add(const Duration(seconds: 1)),
    wheelCircumferenceM: 2.105,
  )!;
  print('speed ${(update.speedMps! * 3.6).toStringAsFixed(1)} km/h');

  // Cycling Power: flags (uint16), then the instantaneous power (sint16).
  final power = CyclingPowerTracker().add([0x00, 0x00, 0xD2, 0x00], at: start)!;
  print('power ${power.powerW} W');
}
