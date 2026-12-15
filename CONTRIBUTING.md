# Contributing

Contributions are accepted under the BSD-3-Clause licence the package is
published under (inbound = outbound); no CLA, no sign-off.

- Run `dart format .`, `dart analyze --fatal-infos` and `dart test` before
  opening a pull request.
- A parser change comes with a test built from real packet bytes, in the
  layout the Bluetooth SIG specification gives. A bug from a sensor in the
  wild is best reported with the bytes it sent.
- The scope is the sensors a cyclist wears or rides with (see the README).
  Trainers and other devices are out of it.
