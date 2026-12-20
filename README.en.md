### Linger

**Version:** r15

- Apps kept alive in RAM after being opened
- Idle pages migrated to ZRAM under pressure
- ZRAM forced to 3 GB
- Five-by-three design
- Cached-apps freezer disabled
- Background process limit removed
- Phantom Process Killer disabled and ceiling raised
- Standby buckets pulled to active
- Doze exemption for the main apps
- Adaptive battery disabled
- App standby disabled
- Battery optimization neutralized
- Memory limiter neutralized
- Protection in the kill queue
- Cached-apps compaction enabled
- Maximum empty-process time raised
- Lock against Google Play Services resync
- Reduced file-cache pressure
- Working-set protection in MGLRU
- Pre-created process pool enabled
- Garbage collector that returns memory without killing
- Wake-up address cache for each app
- Direct storage scheduler
- Read-ahead at 128
- Larger storage queue
- Spaced-out background writes
- Smoothness floor at 60 Hz
- No drop to 30 Hz or below
- Per-app refresh-rate override disabled
- Shortened frame path
- No fence waiting or backpressure
- Three frame buffers
- Animation scales untouched
- Logging in linger.log
- Uninstall that restores the system

After installing and rebooting, wait five minutes for the system to settle before judging smoothness.
