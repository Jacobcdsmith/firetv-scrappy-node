# Fire TV Node Interface

## Device
- Serial: redacted in public documentation
- Model/device: AFTSSS / sheldonp
- Build: PS7702.4965N
- Incremental: 0033455039876
- Android 9 / API 28, ARMv7, kernel 4.4.162+
- Identity: uid=2000(shell)
- Wi-Fi: off
- SELinux: Enforcing

## State
- Frozen on PS7702.4965N.
- USB ADB only.
- No root obtained.
- No OTA or firmware modification performed.
- GhostLock profile probe rejected this device/build (exit 64).

## Transports
- USB ADB: primary and verified.
- Wi-Fi ADB: do not enable.

## Launcher activity
`com.amazon.tv.launcher/.ui.HomeActivity_vNext`

## Verified input commands
```powershell
adb shell input keyevent KEYCODE_HOME
adb shell input keyevent KEYCODE_DPAD_RIGHT
adb shell input keyevent KEYCODE_DPAD_CENTER
adb shell input tap 400 300
adb shell input swipe 400 300 400 700 300
```

## Verified capture
```powershell
cmd /c 'adb exec-out screencap -p > C:\path\to\shot.png'
adb shell uiautomator dump /sdcard/ui.xml
adb pull /sdcard/ui.xml .\ui.xml
```
The `/dev/tty` experiment returned no XML to stdout.

## Latency
See [latency.md](latency.md) for min/average/max timings.

## APK install
- `adb install -r` verified successful.
- Test package `net.stargw.applist` remains installed.

## scrcpy
Backend OK: server connected and video demuxer started. GUI window was not created in Desktop Commander host session (window handle 0, title empty). Classify as host-session-limited, not a device failure. Do not retry GUI through Desktop Commander.

## Known limits
- Shell UID 2000; not root.
- SELinux Enforcing.
- Boot block read was denied.
- System writes, package disabling, and OTG mode changes are not established capabilities.
- Secure screens may ignore input injection.

## Scrappy loop
1. Dump UI hierarchy.
2. Parse text/content-desc/bounds/clickable.
3. Prefer semantic targeting; use screenshot-verified coordinates where labels are absent.
4. Inject one input action.
5. Capture screenshot using exec-out.
6. Verify expected state before continuing.

## Freeze rule
No reboot, no Wi-Fi enable, no OTA, no firmware changes, and no system-settings changes.
