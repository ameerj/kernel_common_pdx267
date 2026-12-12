# Xperia 1 VIII (pdx267) — SukiSU-Nova + SUSFS kernel

Custom Android kernel for the **Sony Xperia 1 VIII (XQ-GE74)**, Customized HK
firmware `73.1.A.2.100` (Android 17). It builds the device's 4 KiB ARM64 kernel
from the Base Android GKI line with **SukiSU-Nova v3.0.0** (root) and **SUSFS**
built in.

- Upstream base: [`android16-6.12-2026-03_r59`](https://github.com/aosp-mirror-neo/kernel_common/tree/android16-6.12-2026-03_r59), commit `202a62288cb6884f0bdcea8a8d47a1a8c4d3e143` (Google CI build `15926011`).
- **`pdx267/sukisu-nova-susfs`** (this branch): the custom kernel — SukiSU-Nova + SUSFS.
- **`pdx267/dev`**: the stock baseline (no SukiSU/SUSFS), for comparison and recovery.

## What's included

- **SukiSU-Nova v3.0.0** root, built into the kernel (`drivers/kernelsu`). Pair it with the SukiSU-Nova Manager v3.0.0 app (`com.sukisu.nova`).
- **SUSFS** (susfs4ksu, `gki-android16-6.12` @ `eb82180c`), built in — `sus_path`, `sus_mount`, `sus_kstat`, `spoof_uname`, `spoof_cmdline_or_bootconfig`, `open_redirect`, `sus_map`, `priority_uid_filter`, plus ksu/susfs symbol hiding and logging.

## Build

Requires x86-64 Linux (or WSL2 on its Linux filesystem), Git, the Android
[`repo` launcher](https://source.android.com/docs/setup/download#installing-repo),
and space for the GKI tools and outputs. Kleaf expects the checkout to be named
`common` in a dedicated empty directory:

```sh
mkdir pdx267-work && cd pdx267-work
git clone --single-branch --branch pdx267/sukisu-nova-susfs https://github.com/ameerj/kernel_common.git common
./common/scripts/pdx267/build.sh --sukisu
```

The script syncs Google's pinned build tools into the parent directory and
builds **your checkout** (it never syncs or replaces `common`). The dependency
manifest comes from the [CI build manifest](https://ci.android.com/builds/submitted/15926011/kernel_aarch64/latest/raw/manifest_15926011.xml)
(original SHA-256 `6309eb8c65a33fc8415b09d578849c88fedf237a8d7b6a51c7c71cb99e0ad38d`);
only the externally owned `common` project and the superproject were removed.

Outputs (relative to the workspace):

- `bazel-bin/common/kernel_aarch64/Image` — the raw kernel.
- `out/pdx267/73.1.A.2.100-sukisu/boot.img` — the **boot** partition image (not `init_boot` / `vendor_boot`). The build verifies its AVB hash, unpacks it, checks the kernel against the Kleaf output, and prints its SHA-256.

For the stock baseline instead, use the `pdx267/dev` branch and run `build.sh`
without `--sukisu` (output goes to `out/pdx267/73.1.A.2.100/`).

## Flash (unlocked bootloader only)

Packaging needs no Sony firmware download: this firmware uses a v4 boot header
with an empty ramdisk and command line. The 96 MiB partition size, rollback
index and boot properties come from the stock `boot.img` (SHA-256
`b4b069fb37eee18db04156cbd3b76607895d44a11fa163dc3ce780d512bb3391`). The result
carries a new AVB hash footer (`algorithm NONE`) — **not** Sony's signature or
the stock GKI certificates — so it boots only on an **unlocked bootloader**.

```sh
fastboot flash boot out/pdx267/73.1.A.2.100-sukisu/boot.img
fastboot reboot
```

Keep your own matching stock `boot.img` for recovery. Do not use this output on
another variant or firmware without validating it separately.

## Verify on device

- SUSFS active: `adb shell su -c ksud susfs status` → `true`.
- Root: the SukiSU-Nova Manager app (`com.sukisu.nova`). [Find the .apk release here](https://github.com/SukiSU-Nova/SukiSU-Nova/releases)
- Kernel: `adb shell cat /proc/version` (banner `6.12.69-android16-6-4k`).

## Licensing

See [`NOTICE.md`](NOTICE.md). Layered licenses: GPL-2.0-only kernel base
(`COPYING`), GPL-2.0 SukiSU in-kernel code (`drivers/kernelsu/LICENSE`), and
GPL-3.0 SUSFS (`LICENSES/upstream/susfs4ksu`). The combined-binary
redistribution question (GPL-2.0 base + GPL-3.0 SUSFS) is documented there and
is **not legal advice**.

## Testing

Tested on the Sony Xperia 1 VIII (XQ-GE74, firmware `73.1.A.2.100`): the kernel
boots, SukiSU-Nova root and SUSFS are active, and no known regressions were found.
The KMI / vendor-module symbol surface is unchanged from stock (ABI check: 0
missing symbols, 0 CRC changes).

## Disclaimer

Unlocked bootloader only. Flashing modifies your device at your own risk; keep a
stock `boot.img` for recovery. No warranty; see the license terms of each component.