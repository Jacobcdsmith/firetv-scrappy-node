# Latency Measurements

**Device:** AFTSSS / sheldonp, build PS7702.4965N  
**Date:** 2026-12-20  
**Method:** Three sequential end-to-end runs per command, timed on Windows host.

| Operation | Min (ms) | Average (ms) | Max (ms) | Runs (ms) |
|---|---:|---:|---:|---|
| exec-out screencap + host write | 1,112 | 1,168 | 1,261 | 1,261 / 1,129 / 1,112 |
| UI dump + pull | 1,905 | 1,926 | 1,941 | 1,941 / 1,905 / 1,934 |
| UI dump /dev/tty | 1,824 | 1,829 | 1,831 | 1,831 / 1,824 / 1,831 |
| input tap | 753 | 770 | 784 | 784 / 753 / 771 |

## Interpretation

- Screenshot streaming to the host is the preferred capture path.
- UI hierarchy extraction remains the slowest observation operation.
- `/dev/tty` did not emit XML to stdout on this device/build; it is not a usable no-pull path here.
- A full sequential observation/action/verification cycle should not be assumed to sustain 1 Hz.
- 0.2–0.3 complete cycles per second is a conservative initial design estimate only. Measure the actual Scrappy loop after implementation.

These are host-to-device round-trip measurements, not isolated device execution benchmarks.
