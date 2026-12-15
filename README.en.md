### Linger

**Version:** r1.4.0


KernelSU module: keeps apps in RAM with the screen off, with fast launching and smooth 60 Hz performance without cutting notifications or apps.

What it does:

- Keeps apps in RAM with the screen off (lmkd + cached processes), as on iOS.
- Fast launching and smooth 60 Hz performance, without changing the animation scales.
- Battery saving with the screen off, without killing notifications or apps.
- Central configuration in `config.sh`, with each area behind a flag.
- `uninstall.sh` restores the system.

### Usage

1. Install the ZIP through KernelSU.
2. Reboot.
3. To keep specific apps, fill in `RETAIN_PKGS` in `config.sh` with the packages, one per line.

### Warning

Not tested on a device. Testing pending: notifications with the screen off, app launching, smoothness and battery.
