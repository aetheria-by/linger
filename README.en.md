**Notice:** that version of Aetheria has known code errors, and installing Aetheria from version 13.8.200 onward is recommended.

### Linger

<p align="center"><a href="README.md"><img alt="🇧🇷 Português" src="https://img.shields.io/badge/%F0%9F%87%A7%F0%9F%87%B7_Portugu%C3%AAs-009739?style=for-the-badge"></a> <a href="README.it.md"><img alt="🇮🇹 Italiano" src="https://img.shields.io/badge/%F0%9F%87%AE%F0%9F%87%B9_Italiano-CE2B37?style=for-the-badge"></a> <a href="README.ru.md"><img alt="🇷🇺 Русский" src="https://img.shields.io/badge/%F0%9F%87%B7%F0%9F%87%BA_%D0%A0%D1%83%D1%81%D1%81%D0%BA%D0%B8%D0%B9-0039A6?style=for-the-badge"></a> <a href="README.sco.md"><img alt="🏴󠁧󠁢󠁳󠁣󠁴󠁿 Scots" src="https://img.shields.io/badge/Scots-0065BF?style=for-the-badge&logo=data%3Aimage%2Fsvg%2Bxml%3Bbase64%2CPHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHZpZXdCb3g9IjAgMCA2MCAzNiI%2BPHJlY3Qgd2lkdGg9IjYwIiBoZWlnaHQ9IjM2IiBmaWxsPSIjMDA2NUJGIi8%2BPHBhdGggZD0iTTAgMCBMNjAgMzYgTTYwIDAgTDAgMzYiIHN0cm9rZT0iI2ZmZiIgc3Ryb2tlLXdpZHRoPSI3Ii8%2BPC9zdmc%2B"></a> <a href="README.en.md"><img alt="🇬🇧 English" src="https://img.shields.io/badge/%F0%9F%87%AC%F0%9F%87%A7_English-012169?style=for-the-badge"></a> <a href="README.ca.md"><img alt="🇪🇸 Català" src="https://img.shields.io/badge/%F0%9F%87%AA%F0%9F%87%B8_Catal%C3%A0-C60B1E?style=for-the-badge"></a></p>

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
