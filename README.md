<p align="center">
  <strong>FIRE TV · ADB · SCRAPPY</strong><br>
  <sub>A reproducible, non-root automation-node validation</sub>
</p>

<p align="center">
  <a href="docs/technical-report.md">Technical report</a> ·
  <a href="docs/reproduction.md">Reproduce the tests</a> ·
  <a href="docs/node-interface.md">Node contract</a> ·
  <a href="docs/latency.md">Latency data</a>
</p>


<p align="center">
  <img alt="Device: Fire TV Stick AFTSSS" src="https://img.shields.io/badge/device-AFTSSS%20%2F%20sheldonp-orange">
  <img alt="Android 9, API 28" src="https://img.shields.io/badge/Android-9%20(API%2028)-green">
  <img alt="Transport: USB ADB" src="https://img.shields.io/badge/transport-USB%20ADB-blue">
  <img alt="Root: not established" src="https://img.shields.io/badge/root-not%20established-lightgrey">
  <img alt="Status: one-device validation" src="https://img.shields.io/badge/status-one--device%20validation-yellow">
</p>

---

# Turn a Fire TV Stick into an ADB automation node

This repository documents a real-device investigation of an **Amazon Fire TV Stick 3rd Gen (AFTSSS / sheldonp)** as a USB-connected Android automation endpoint for **Scrappy**.

The goal is narrow: establish what a normal ADB shell can observe and control, measure round-trip cost, and publish enough evidence for another developer to repeat the work.

> **Result:** USB ADB identity/reconnect, input injection, screenshots, UI hierarchy extraction, launcher activity resolution, and APK installation were verified on one device running Fire OS build <code>PS7702.4965N</code>. The device was not rooted or modified.

**This is a device-specific validation, not a root guide, exploit, universal compatibility claim, or finished automation framework.**

![Settings screen captured from the reference device over USB ADB](evidence/launcher-shot.png)

<sub>Captured from the reference device over USB ADB (Settings screen, 1920x1080 PNG). Raw UI hierarchy: [evidence/launcher-ui.xml](evidence/launcher-ui.xml), 62 nodes with sparse semantic labels.</sub>

## Reference results (2026-12-20, build PS7702.4965N)

```text
device        AFTSSS / sheldonp · Android 9 (API 28) · ARMv7
shell         uid=2000(shell) · SELinux Enforcing · Wi-Fi off
input         keyevent / tap / swipe .......... PASS (exit 0)
screenshot    exec-out PNG .................... PASS · avg 1,168 ms
ui hierarchy  dump + pull, 62 nodes ........... PASS · avg 1,926 ms
launcher      activity resolved ............... com.amazon.tv.launcher/.ui.HomeActivity_vNext
apk install   net.stargw.applist v17 .......... PASS (left installed)
root          ................................. NOT ESTABLISHED
```

Timings are three sequential end-to-end host runs per operation, not device-only benchmarks. Full data: [docs/latency.md](docs/latency.md).

## Quickstart

1. Install Android SDK Platform Tools, connect the Stick over a data-capable USB ADB path, and approve the host key.
2. Run the bundled PowerShell validation script from the repo root. Identity, screenshot, UI dump, and timings run by default; input tests are opt-in.
3. Compare your artifacts against the reference results above and the [reproduction guide](docs/reproduction.md). The script redacts the device serial in its summary output.


## At a glance

| Capability | Observed result |
|---|---|
| USB ADB connect / reconnect | **PASS** |
| Key events, tap, swipe | **PASS** |
| PNG screenshot capture | **PASS** |
| UI hierarchy XML | **PASS** · 62 nodes |
| Launcher activity | **RESOLVED** |
| APK install | **PASS** |
| scrcpy server / video backend | **PASS** |
| scrcpy visible GUI in remote host session | **HOST-SESSION-LIMITED** |
| Root / privileged system access | **NOT ESTABLISHED** |

## Why this is interesting

A Fire TV device can serve as a low-cost, physically separate Android endpoint controlled over USB. The engineering constraint is not whether ADB can send a tap; it is whether Scrappy can observe the resulting state quickly and reliably enough to make the next decision.

| Operation | Average | Min–max |
|---|---:|---:|
| Screenshot via <code>exec-out</code> | 1.168 s | 1.112–1.261 s |
| UI dump + pull | 1.926 s | 1.905–1.941 s |
| Input tap | 0.770 s | 0.753–0.784 s |

The sampled launcher hierarchy is semantically sparse: the first 20 sampled nodes had empty <code>text</code> and <code>content-desc</code> values and were not clickable. Screenshot-backed coordinate targeting is therefore a necessary fallback, with visual verification after actions.

## System shape

~~~mermaid
flowchart LR
    A[Scrappy controller] --> B[ADB client on host]
    B -->|USB cable| C[Fire TV Stick]
    C --> D[Android input service]
    C --> E[UIAutomator]
    C --> F[screencap]
    D --> G[Launcher / app UI]
    E -->|XML over ADB| A
    F -->|PNG over ADB| A
    G -->|visible state| F
~~~

Treat each controller action as a transaction: observe → choose one action → execute → capture → verify → continue. Stop on mismatch; never blindly replay stale coordinates.

## Start here

- **New to the repo?** [Reproduction guide](docs/reproduction.md): prerequisites, copy-paste commands, expected outputs, and a runnable PowerShell script.
- **Measured facts:** [Technical report](docs/technical-report.md) and [Latency data](docs/latency.md).
- **Controller design:** [Node interface contract](docs/node-interface.md).
- **Raw evidence:** [Settings screenshot](evidence/launcher-shot.png) · [UI hierarchy XML](evidence/launcher-ui.xml).

## Device under test

| Field | Observed value |
|---|---|
| Product / model | Amazon Fire TV Stick 3rd Gen / AFTSSS |
| Codename | sheldonp |
| Android | 9 · API 28 |
| Architecture | ARMv7 |
| Build display ID | <code>PS7702.4965N</code> |
| Incremental build | <code>0033455039876</code> |
| Kernel | <code>4.4.162+</code> |
| ADB shell identity | <code>uid=2000(shell)</code> |
| SELinux | Enforcing |
| Transport | USB ADB |
| Wi-Fi | Disabled |

The unique device serial is intentionally excluded. Use your own serial in all commands.

## Safety and scope

- No root access was obtained; no boot/system partition was written.
- No OTA, downgrade, or firmware modification was performed in this validation. Wi-Fi ADB is not used in the frozen configuration; the reference device is kept on USB ADB with Wi-Fi disabled.
- The test APK was left installed on the original test device.
- GhostLock rejected this exact device/build. Do not substitute a nearby device profile.
- The reference device is intentionally frozen on its known firmware.

Read the [freeze rule](docs/node-interface.md#freeze-rule) before experimenting.

## Repository map

~~~text
.
├── README.md
├── CITATION.cff
├── CONTRIBUTING.md
├── SECURITY.md
├── docs/
│   ├── technical-report.md
│   ├── reproduction.md
│   ├── node-interface.md
│   └── latency.md
├── scripts/
│   └── Invoke-FireTvValidation.ps1
└── evidence/
    ├── launcher-shot.png
    └── launcher-ui.xml
~~~

Contributions should include model, build display ID, incremental build, Android version, host OS, ADB version, transport, exact commands, raw output, and a clear distinction between observation and hypothesis.

<p align="center"><sub>One AFTSSS / sheldonp · 2026-12-20 · USB ADB · non-root</sub></p>
