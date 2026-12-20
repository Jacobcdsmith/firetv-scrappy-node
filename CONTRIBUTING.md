# Contributing

This repository is a device-specific validation record. Contributions that
extend the evidence are welcome; claims without evidence are not merged.

## Reporting a reproduction

Open an issue or pull request with all of the following:

- Device model and codename (for example AFTSSS / sheldonp)
- Build display ID and incremental build
- Android version / API level
- Host OS and ADB version
- Transport used (USB ADB or other, stated plainly)
- Exact commands run
- Raw output, with the device serial redacted
- A clear separation between what you observed and what you hypothesize

Do not publish your device serial, MAC addresses, SSIDs, or account details
in issues, pull requests, screenshots, or artifacts. Check
`validation-summary.json` before attaching it.

## Scope rules

- No root guides, exploit code, or firmware-modification instructions.
- No instructions to enable Wi-Fi ADB on the preserved reference device.
- Negative results are first-class contributions. A clean "this did not
  work on build X" with raw output is worth more than an untested fix.

## Documentation changes

Keep measured values tied to their source. If you change a number, cite the
run that produced the new one. Estimates must be labeled as estimates.
