# Technical Report: Fire TV as a Headless ADB Automation Node

**Test date:** 2026-12-20  
**Device:** Amazon Fire TV Stick 3rd Gen (AFTSSS / sheldonp)  
**Build:** PS7702.4965N  
**Project:** Scrappy

## Abstract

This investigation evaluated a locked-down Fire TV Stick as an automation endpoint without root, firmware modification, or network connectivity. On this AFTSSS / sheldonp device, USB ADB provided shell access, input injection, screenshot capture, UI hierarchy extraction, launcher invocation, and APK installation. UI hierarchy extraction plus pull averaged approximately 1.93 seconds; screenshot capture averaged approximately 1.17 seconds. The launcher hierarchy exposes sparse semantic labels in the sampled nodes, requiring visual or coordinate fallback.

This is a device-specific validation, not a root method, exploit, or universal Fire OS compatibility claim.

## 1. Device and firmware

| Property | Observed value |
|---|---|
| Product / model | AFTSSS |
| Device codename | sheldonp |
| Android | 9 / API 28 |
| Architecture | ARMv7 |
| Display build ID | PS7702.4965N |
| Incremental | 0033455039876 |
| Kernel | 4.4.162+ |
| Shell identity | uid=2000(shell) |
| SELinux | Enforcing |
| Wi-Fi | Off (global wifi_on returned 0) |
| Boot complete | 1 |

The unique hardware serial is intentionally redacted from this public report.

## 2. Firmware preservation and GhostLock investigation

GhostLock v1.1.0 was evaluated as a possible root route. One explicitly authorized foreground probe rejected the device profile:

```text
[-] profile rejected: no built-in profile matches this device
EXIT=64
```

The nearby `sheldon` profile is not the same device variant and its incremental allowlist does not match this build. No matching PS7702 profile was found in the examined source branch. A shell-level read attempt against the boot block device was denied. No boot partition write, firmware change, or root access occurred.

**Disposition:** the tested GhostLock path is closed for this build unless a matching device/firmware-specific profile becomes available. Do not substitute a nearby profile or use OTA/downgrade as an experimental workaround.

## 3. USB ADB transport and reconnect

USB ADB was the only transport used. The following sequence was verified: device enumeration, `adb get-state`, shell command, disconnect, ADB server restart, rediscovery, and a subsequent shell command. The device returned to state `device`. Wi-Fi remained disabled.

## 4. Input injection

All five commands returned exit code 0:

```powershell
adb shell input keyevent KEYCODE_HOME
adb shell input keyevent KEYCODE_DPAD_RIGHT
adb shell input keyevent KEYCODE_DPAD_CENTER
adb shell input tap 400 300
adb shell input swipe 400 300 400 700 300
```

Exit code 0 verifies command acceptance, not that every gesture produced a specific UI transition. Scrappy must verify the resulting screen.

## 5. Screenshot capture

The preferred host-side capture path is:

```powershell
cmd /c 'adb exec-out screencap -p > C:\path\to\shot.png'
```

Use `cmd /c` for binary redirection to avoid Windows PowerShell text-stream transformations. Three measured captures passed PNG signature validation and exceeded 10 KB; the observed image size was 267,845 bytes.

![Fire TV launcher screenshot](../evidence/launcher-shot.png)

## 6. UI hierarchy extraction

The verified XML path:

```powershell
adb shell uiautomator dump /sdcard/ui.xml
adb pull /sdcard/ui.xml .\launcher-ui.xml
```

The XML parsed successfully and contained 62 node elements. The first 20 sampled nodes had empty `text`, empty `content-desc`, and `clickable=false`.

The direct TTY experiment:

```powershell
adb shell uiautomator dump /dev/tty
```

returned a status line indicating the dump destination, but did not emit parseable XML to stdout. This device/build therefore has no verified no-pull XML fast path through this command.

Raw evidence: [launcher-ui.xml](../evidence/launcher-ui.xml).

## 7. Measured latency

Three sequential runs were timed on the Windows host. These are end-to-end host timings, not device-only benchmarks.

| Operation | Min (ms) | Average (ms) | Max (ms) |
|---|---:|---:|---:|
| exec-out screencap + host write | 1,112 | 1,168 | 1,261 |
| UI dump + pull | 1,905 | 1,926 | 1,941 |
| UI dump to /dev/tty | 1,824 | 1,829 | 1,831 |
| input tap | 753 | 770 | 784 |

See [latency.md](latency.md) for interpretation and run values.

A serial dump → parse → tap → screenshot cycle should not be assumed to sustain 1 Hz. An initial event-driven loop or roughly 0.2–0.3 complete cycles per second is a conservative design estimate, not a measured Scrappy throughput result.

## 8. Launcher and app control

The package manager resolved the launcher activity to:

```text
com.amazon.tv.launcher/.ui.HomeActivity_vNext
```

Starting that resolved activity returned exit code 0; Android reported that the already-running topmost instance received the intent. The attempted `.MainActivity` component was not the resolved activity.

## 9. APK installation

A small F-Droid AppList APK was used as an installation-capability test:

- Package: `net.stargw.applist`
- Version: 17
- APK size: 1,788,986 bytes
- SHA-256: `024FCA08FB1C4D7CB2537A374D52303F2861388076A99D8662BDF99C25B8D33D`

`adb install -r` returned `Success`. Package listing and `pm path` confirmed installation under `/data/app`. The test app was left installed.

## 10. scrcpy: backend versus GUI

scrcpy 3.3.4 pushed its server to the device, connected, identified the AFTSSS / Android 9 target, and initialized the video demuxer. The Desktop Commander host session reported a zero GUI window handle and empty title. The process remained alive during the smoke test and was terminated cleanly.

**Classification:** scrcpy backend OK; GUI host-session-limited / unconfirmed. The missing visible window is not evidence of a Fire TV device failure. Human viewing should be tested from an interactive desktop terminal. Scrappy does not need the scrcpy GUI.

## 11. Security boundaries and limitations

- ADB shell identity is `uid=2000(shell)`, not root.
- SELinux is Enforcing.
- A boot block read attempt was denied.
- No system write or root capability was established.
- Package installation was verified; package disabling was not.
- OTG mode changes were not tested.
- Protected or secure screens may ignore input injection; this was not exhaustively tested.
- Wi-Fi ADB must remain disabled for this preserved configuration.

## 12. Proposed Scrappy control loop

1. Dump the UI hierarchy and parse node text, content description, bounds, and clickable state.
2. Prefer semantic targeting when useful labels exist.
3. When labels are absent, identify a target from a screenshot and use conservative coordinate targeting.
4. Inject one action at a time.
5. Capture a screenshot through `exec-out screencap -p`.
6. Compare the resulting screen with the expected state.
7. Stop on mismatch; do not blindly replay coordinates.
8. Record action, target, duration, and observed result.

## 13. Freeze rule

Preserve the device on build PS7702.4965N:

- No reboot.
- No Wi-Fi enablement.
- No OTA or firmware update/downgrade.
- No system-settings changes.
- No further GhostLock execution without a matching firmware-specific profile and separate authorization.

## Conclusion

This specific Fire TV Stick is a verified USB ADB automation endpoint for non-root input, screenshots, hierarchy extraction, launcher invocation, and APK installation. The key engineering constraint is UI observation latency, compounded by sparse semantic labels in the launcher hierarchy. The next step is a conservative Scrappy controller with screenshot-based state verification and per-action telemetry, not further root attempts or scrcpy GUI retries from a non-interactive host session.
