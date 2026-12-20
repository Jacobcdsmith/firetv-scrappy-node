[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Serial,

    [string]$OutputDirectory = ".\artifacts",

    [ValidateRange(1, 20)]
    [int]$Runs = 3,

    [switch]$RunInputTests
)

$ErrorActionPreference = "Stop"

function Invoke-Adb {
    param([string[]]$AdbArgs)
    $output = & adb @AdbArgs 2>&1
    $exitCode = $LASTEXITCODE
    if ($exitCode -ne 0) {
        throw "ADB failed (exit $exitCode): adb $($AdbArgs -join ' ') $([Environment]::NewLine) $($output -join [Environment]::NewLine)"
    }
    return ($output -join [Environment]::NewLine)
}

function Measure-Operation {
    param([string]$Name, [scriptblock]$Action)
    $samples = @()
    for ($i = 0; $i -lt $Runs; $i++) {
        $timer = [System.Diagnostics.Stopwatch]::StartNew()
        & $Action
        $timer.Stop()
        $samples += [math]::Round($timer.Elapsed.TotalMilliseconds, 1)
    }
    [pscustomobject]@{
        Operation = $Name
        RunsMs = ($samples -join " / ")
        MinMs = [math]::Round(($samples | Measure-Object -Minimum).Minimum, 1)
        AverageMs = [math]::Round(($samples | Measure-Object -Average).Average, 1)
        MaxMs = [math]::Round(($samples | Measure-Object -Maximum).Maximum, 1)
    }
}

if (-not (Get-Command adb -ErrorAction SilentlyContinue)) {
    throw "adb.exe was not found on PATH. Install Android Platform Tools first."
}

New-Item -ItemType Directory -Force -Path $OutputDirectory | Out-Null
$OutputDirectory = (Resolve-Path $OutputDirectory).Path

Write-Host "== Fire TV ADB validation ==" -ForegroundColor Cyan
$serialHash = [System.BitConverter]::ToString(
    [System.Security.Cryptography.SHA256]::Create().ComputeHash(
        [System.Text.Encoding]::UTF8.GetBytes($Serial))).Replace("-", "").Substring(0, 12).ToLower()
Write-Host "Serial: [redacted, sha256:$serialHash]"
Write-Host "Output: $OutputDirectory"

$state = Invoke-Adb @("-s", $Serial, "get-state")
if ($state.Trim() -ne "device") {
    throw "Expected ADB state 'device'; received '$state'."
}

$model = Invoke-Adb @("-s", $Serial, "shell", "getprop", "ro.product.model")
$build = Invoke-Adb @("-s", $Serial, "shell", "getprop", "ro.build.display.id")
$android = Invoke-Adb @("-s", $Serial, "shell", "getprop", "ro.build.version.release")
$identity = Invoke-Adb @("-s", $Serial, "shell", "id")

[pscustomobject]@{
    SerialSha256Prefix = $serialHash
    State = $state.Trim()
    Model = $model.Trim()
    Build = $build.Trim()
    Android = $android.Trim()
    ShellIdentity = $identity.Trim()
} | Format-List

$shot = Join-Path $OutputDirectory "launcher.png"
$cmdLine = 'adb -s "{0}" exec-out screencap -p > "{1}"' -f $Serial, $shot
& $env:ComSpec /d /c $cmdLine
if ($LASTEXITCODE -ne 0 -or -not (Test-Path $shot) -or (Get-Item $shot).Length -lt 8) {
    throw "Screenshot capture failed or produced an empty file."
}
$png = [System.IO.File]::ReadAllBytes($shot)
if ($png[0] -ne 137 -or $png[1] -ne 80 -or $png[2] -ne 78 -or $png[3] -ne 71) {
    throw "Screenshot does not have a valid PNG signature."
}
Write-Host "Screenshot: $shot ($((Get-Item $shot).Length) bytes)" -ForegroundColor Green

$remoteXml = "/sdcard/scrappy-validation-ui.xml"
$localXml = Join-Path $OutputDirectory "launcher-ui.xml"
$null = Invoke-Adb @("-s", $Serial, "shell", "uiautomator", "dump", $remoteXml)
$null = Invoke-Adb @("-s", $Serial, "pull", $remoteXml, $localXml)
[xml]$ui = Get-Content $localXml -Raw
$nodeCount = $ui.SelectNodes("//node").Count
Write-Host "UI hierarchy: $localXml ($nodeCount nodes)" -ForegroundColor Green

if ($RunInputTests) {
    Write-Warning "Input tests will move focus and interact with the current screen."
    $inputCommands = @(
        @("shell", "input", "keyevent", "KEYCODE_HOME"),
        @("shell", "input", "keyevent", "KEYCODE_DPAD_RIGHT"),
        @("shell", "input", "keyevent", "KEYCODE_DPAD_CENTER"),
        @("shell", "input", "tap", "400", "300"),
        @("shell", "input", "swipe", "400", "300", "400", "700", "300")
    )
    foreach ($inputCommand in $inputCommands) {
        $null = Invoke-Adb (@("-s", $Serial) + $inputCommand)
        Write-Host ("Accepted: adb shell {0}" -f ($inputCommand[1..($inputCommand.Count-1)] -join " ")) -ForegroundColor Green
    }
    Write-Warning "Exit code 0 confirms command acceptance, not the resulting UI state. Inspect a fresh screenshot."

    $tapMeasurement = Measure-Operation "input tap" {
        $null = Invoke-Adb @("-s", $Serial, "shell", "input", "tap", "400", "300")
    }
    $tapMeasurement | Format-Table -AutoSize
}

$measurements = @()
$measurements += Measure-Operation "exec-out screenshot" {
    $measurePath = Join-Path $OutputDirectory "timing-shot.png"
    $line = 'adb -s "{0}" exec-out screencap -p > "{1}"' -f $Serial, $measurePath
    & $env:ComSpec /d /c $line
    if ($LASTEXITCODE -ne 0) { throw "Screenshot timing run failed." }
}
$measurements += Measure-Operation "uiautomator dump + pull" {
    $null = Invoke-Adb @("-s", $Serial, "shell", "uiautomator", "dump", $remoteXml)
    $null = Invoke-Adb @("-s", $Serial, "pull", $remoteXml, (Join-Path $OutputDirectory "timing-ui.xml"))
}

$measurements | Format-Table -AutoSize
$measurements | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDirectory "latency-results.csv")

$null = Invoke-Adb @("-s", $Serial, "shell", "rm", "-f", $remoteXml)

$summary = [pscustomobject]@{
    CapturedAt = (Get-Date).ToString("o")
    SerialSha256Prefix = $serialHash
    Model = $model.Trim()
    Build = $build.Trim()
    Android = $android.Trim()
    UiNodeCount = $nodeCount
    ScreenshotPath = $shot
    UiXmlPath = $localXml
    RunsPerMeasurement = $Runs
    Measurements = $measurements
    InputTestsRequested = [bool]$RunInputTests
}
$summary | ConvertTo-Json -Depth 5 | Set-Content -Encoding UTF8 (Join-Path $OutputDirectory "validation-summary.json")

Write-Host "Validation complete. Temporary device file removed. No reboot, settings changes, Wi-Fi changes, package changes, or root actions were performed." -ForegroundColor Cyan
