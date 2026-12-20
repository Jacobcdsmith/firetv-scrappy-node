# Reproduce the Fire TV ADB validation

Windows 10/11 + PowerShell + Android SDK Platform Tools. The reference device is an Amazon Fire TV Stick 3rd Gen (AFTSSS / sheldonp); other devices may behave differently.

## 1. Prerequisites

- Install Android SDK Platform Tools and make <code>adb.exe</code> available on PATH.
- Connect the Fire TV using a data-capable USB connection and an appropriate USB ADB setup.
- ADB authorization must already be configured. Approve the host key on the device if prompted.

~~~powershell
adb version
where.exe adb
adb devices -l
~~~

## 2. Select and identify the device

Copy the serial from <code>adb devices -l</code>. Do not publish it.

~~~powershell
$Serial = "YOUR_DEVICE_SERIAL"
adb -s $Serial get-state
adb -s $Serial shell getprop ro.product.model
adb -s $Serial shell getprop ro.build.display.id
adb -s $Serial shell getprop ro.build.version.release
adb -s $Serial shell id
~~~

Reference results: state <code>device</code>, model <code>AFTSSS</code>, build <code>PS7702.4965N</code>, Android <code>9</code>, shell identity <code>uid=2000(shell)</code>.

If state is <code>unauthorized</code>, approve the host key. If no device appears, inspect cable, USB path, host driver, and device authorization before changing device settings.

## 3. Capture a screenshot

~~~powershell
New-Item -ItemType Directory -Force .\artifacts | Out-Null
$Shot = (Resolve-Path .\artifacts).Path + "\launcher.png"
cmd.exe /d /c ('adb -s ' + $Serial + ' exec-out screencap -p > "' + $Shot + '"')
Get-Item $Shot | Select-Object FullName, Length
~~~

Expected: a non-empty PNG. Open it and confirm the captured screen. CMD redirection is used to preserve binary PNG output; legacy Windows PowerShell redirection may transform binary streams.

## 4. Dump and inspect the UI hierarchy

~~~powershell
adb -s $Serial shell uiautomator dump /sdcard/ui.xml
adb -s $Serial pull /sdcard/ui.xml .\artifacts\launcher-ui.xml
[xml]$Ui = Get-Content .\artifacts\launcher-ui.xml -Raw
$Nodes = $Ui.SelectNodes("//node")
"Node count: $($Nodes.Count)"
$Nodes | Select-Object -First 20 -ExpandProperty OuterXml
~~~

Reference launcher: valid XML with 62 node elements. The first 20 sampled nodes had empty <code>text</code> and <code>content-desc</code>, and <code>clickable=false</code>.

The <code>uiautomator dump /dev/tty</code> experiment returned a status line but no parseable XML on stdout on this build. It is not a verified fast path.

## 5. Optional input smoke test

**This moves focus and interacts with the visible UI.** Run only when that is acceptable.

~~~powershell
adb -s $Serial shell input keyevent KEYCODE_HOME
adb -s $Serial shell input keyevent KEYCODE_DPAD_RIGHT
adb -s $Serial shell input keyevent KEYCODE_DPAD_CENTER
adb -s $Serial shell input tap 400 300
adb -s $Serial shell input swipe 400 300 400 700 300
~~~

Exit code 0 means Android accepted a command. It does not prove the intended UI transition occurred. Capture and inspect a screenshot after actions.

## 6. Resolve the launcher activity

~~~powershell
adb -s $Serial shell cmd package resolve-activity --brief com.amazon.tv.launcher
~~~

Reference result:

~~~text
com.amazon.tv.launcher/.ui.HomeActivity_vNext
~~~

Resolve components on the target build; do not guess activity names.

## 7. Optional APK installation test

This is a separate state-changing test. The original validation installed F-Droid AppList v17 and intentionally left it installed. For another test device, use an APK you independently obtained and trust:

~~~powershell
$Apk = "C:\path\to\your-test.apk"
Get-FileHash $Apk -Algorithm SHA256
adb -s $Serial install -r $Apk
adb -s $Serial shell pm list packages
~~~

The reference package was <code>net.stargw.applist</code>, version 17. Its SHA-256 is in the [technical report](technical-report.md#9-apk-installation). Do not install an unknown APK just to test ADB.

## 8. Run the bundled validation script

From the repository root:

~~~powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\scripts\Invoke-FireTvValidation.ps1 -Serial "YOUR_DEVICE_SERIAL"
~~~

The default run checks identity, captures a screenshot, dumps and parses UI XML, and records timings. Input tests are opt-in:

~~~powershell
.\scripts\Invoke-FireTvValidation.ps1 -Serial "YOUR_DEVICE_SERIAL" -RunInputTests
~~~

Artifacts are written to `.\artifacts`. The script redacts the device serial in its console summary and `validation-summary.json` (a truncated SHA-256 fingerprint is recorded instead), removes its temporary UI dump file from the device when it finishes, and does not reboot, enable Wi-Fi, change system settings, install/remove packages, or attempt root. With `-RunInputTests`, it also times the input tap so the reference tap latency has a script path.

## 9. Reference latency

Three sequential end-to-end host-side runs per operation:

| Operation | Min | Average | Max |
|---|---:|---:|---:|
| Screenshot capture | 1,112 ms | 1,168 ms | 1,261 ms |
| UI dump + pull | 1,905 ms | 1,926 ms | 1,941 ms |
| UI dump to <code>/dev/tty</code> | 1,824 ms | 1,829 ms | 1,831 ms |
| Input tap | 753 ms | 770 ms | 784 ms |

These are host-to-device round trips, not device-only benchmarks. Full run values: [latency.md](latency.md).

## 10. Troubleshooting

| Symptom | Check |
|---|---|
| No device listed | Data cable, USB path/driver, device awake, ADB exposed |
| <code>unauthorized</code> | Approve host key on device |
| <code>offline</code> | Recheck cable and device state |
| Empty screenshot | Check command quoting, ADB state, output path |
| UI dump fails | Confirm device awake and UI stable |
| Sparse labels | Use screenshot-backed targeting and verify transitions |
| Tap accepted, no visible change | Exit 0 is not proof of UI transition |
| scrcpy has no GUI in service session | Backend may work while host cannot create an interactive window |

## 11. Safety boundary

The reference device was preserved on build <code>PS7702.4965N</code>. This project does not instruct readers to root, downgrade, enable Wi-Fi ADB, modify partitions, or change system settings. See the [node interface freeze rule](node-interface.md#freeze-rule).
