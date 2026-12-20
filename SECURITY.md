# Security

## Scope of this project

This repository documents non-root USB ADB validation of one Fire TV Stick
(AFTSSS / sheldonp, build PS7702.4965N). It contains no exploit code, no
root method, and no firmware-modification instructions, and it does not
accept contributions that add them.

## Safety boundaries

- The reference device is intentionally frozen on its known firmware:
  no OTA, downgrade, reboot experiments, or Wi-Fi enablement.
- ADB access is powerful. Only enable it on devices you own, approve host
  keys deliberately, and never expose ADB over a network you do not control.
- Redact device serials and network identifiers before sharing artifacts.

## Reporting a concern

If you find sensitive information in this repository (a serial, a network
name, account data) or a safety problem in the documentation, open a GitHub
issue describing the file and line. Do not include the sensitive value
itself in the issue.
