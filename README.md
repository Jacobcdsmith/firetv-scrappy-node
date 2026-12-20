# Fire TV as a Headless ADB Automation Node

A documented validation of an Amazon Fire TV Stick 3rd Gen (AFTSSS / sheldonp) as a USB-connected, non-root Android automation endpoint for the Scrappy project.

**Result:** core ADB control, input injection, screenshot capture, UI hierarchy extraction, launcher invocation, and APK installation were verified on one device running build `PS7702.4965N`.

This is a device-specific engineering report, **not** a root method, exploit, or universal Fire OS compatibility claim.

## Start here

- [Technical validation report](docs/technical-report.md)
- [Node interface contract](docs/node-interface.md)
- [Measured latency and design implications](docs/latency.md)
- [Launcher screenshot](evidence/launcher-shot.png)
- [Raw launcher UI hierarchy](evidence/launcher-ui.xml)

## Key results

| Capability | Result |
|---|---|
| USB ADB identity and reconnect | PASS |
| Input injection | PASS (HOME, DPAD_RIGHT, DPAD_CENTER, tap, swipe) |
| Screenshot capture | PASS |
| UI hierarchy dump and XML parsing | PASS (62 nodes) |
| Launcher resolution and invocation | PASS |
| APK installation | PASS (`net.stargw.applist` remains installed) |
| scrcpy backend | PASS |
| scrcpy visible GUI in Desktop Commander | Host-session-limited; not a device failure |
| Root / system writes | Not available; shell UID 2000 |

## Device under test

- Model/device: Amazon Fire TV Stick 3rd Gen, AFTSSS / sheldonp
- Android: 9 / API 28, ARMv7
- Build: `PS7702.4965N`
- Incremental: `0033455039876`
- Kernel: `4.4.162+`
- Identity: `uid=2000(shell)`
- SELinux: Enforcing
- Wi-Fi: disabled; USB ADB only

The full serial is intentionally omitted from this public repository. Substitute your own device serial in the commands.

## Scrappy design implication

The measured UI dump + pull path averages about 1.93 seconds; screenshot capture averages about 1.17 seconds; an input tap averages about 0.77 seconds. A sequential dump → decision → tap → screenshot cycle therefore cannot be assumed to run at 1 Hz. The sampled launcher hierarchy also has empty text and content-description fields on the first 20 nodes, so coordinate-based targeting with screenshot verification is necessary for this screen.

## Safety / scope

The tested device was preserved on its existing firmware. No reboot, Wi-Fi enablement, OTA, firmware modification, or system-settings changes were performed during final validation. Do not enable Wi-Fi ADB or attempt firmware changes based on this report.

See the [freeze rule and boundaries](docs/node-interface.md#freeze-rule).

## Reproducibility

This repository contains a report and evidence from one device/host session. It does not yet contain a general-purpose automation client. Commands are documented in the technical report; replace the serial placeholder with your own serial.

## Contributions

Corrections, additional device/build measurements, and reproducible observations are welcome. Include exact model, build display ID, incremental build, Android version, host OS, transport, command, and raw output. Clearly label unverified hypotheses.
