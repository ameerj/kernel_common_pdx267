# NOTICE — license situation for this repository

This repository is the complete corresponding source for a custom Android
kernel: the Sony Xperia 1 VIII (XQ-GE74, firmware `73.1.A.2.100`) GKI kernel
with SukiSU-Nova (root) and SUSFS built in. It is self-contained — the source,
build scripts, configuration and license texts all live here; there is no
separate companion repository.

## Components and licenses

| Component | License | Where / source |
|---|---|---|
| Linux / GKI common kernel | GPL-2.0-only | `COPYING`; base `kernel/common` @ `202a62288cb6` (android.googlesource.com, CI build 15926011) |
| SukiSU-Nova (in-kernel root code) | GPL-2.0 | `drivers/kernelsu/LICENSE`; SukiSU-Nova v3.0.0 `kernel/` subtree @ `c60f21b9e00e` |
| SukiSU-Nova (project root) | GPL-3.0 | `LICENSES/upstream/SukiSU-Nova`; governs the project (manager app, etc.), not the in-kernel code |
| SUSFS (susfs4ksu) | GPL-3.0 | `LICENSES/upstream/susfs4ksu`; `gitlab.com/simonpunk/susfs4ksu`, branch `gki-android16-6.12` @ `eb82180c` |
| KernelSU (tiann, upstream root) | GPL-3.0 | code **not** shipped here — the in-kernel tree is SukiSU-Nova's |

## The layering

The kernel base (Linux/GKI common) is **GPL-2.0-only**. At the pinned
SukiSU-Nova revision (`c60f21b9e00e`) the project-root LICENSE is GPL-3.0, but
the `kernel/` subtree — the code actually built into the kernel as
`drivers/kernelsu` — ships a **GPL-2.0** LICENSE, so the in-kernel SukiSU code
is GPL-2.0 and aligns with the base.

SUSFS (susfs4ksu) is **GPL-3.0**, and its core (`fs/susfs.c`,
`include/linux/susfs*.h`, the `susfs_extension` under `drivers/kernelsu`) is
built into the kernel. That GPL-3.0 component is what combines with the
GPL-2.0-only base in a single binary.

## The unresolved point

Per the FSF's published position, GPL-2.0-only code cannot be unilaterally
upgraded to GPL-3.0 by downstream parties, and no "or later" permission has been
obtained from the upstream copyright holders of the GPL-2.0-only base. The
binary-redistribution compatibility of this combined kernel image (GPL-2.0 base
+ GPL-3.0 SUSFS) is therefore **unresolved**; adding notices does not resolve
it, and no upstream license change has been obtained.

## Corresponding source

This repository publishes the complete corresponding source: the full kernel
tree at the pinned base (`202a62288cb6`) plus the SukiSU-Nova/SUSFS integration
commits, the build configuration (`sukisu_defconfig.fragment`), and the build
scripts (`scripts/pdx267/`). Anyone may rebuild from source; rebuilding from the
published source under the applicable license terms is the unambiguously clean
path.

## Distribution note

The boot image and release assets are published following the established
community practice for stock-firmware kernel modifications (KernelSU/SUSFS
project repositories and device-forum distributions). This is the maintainer's
choice, made with the limitation above explicitly documented. It is not a claim
that the combined binary is compatible with every license term.

This NOTICE documents the license situation; it is **not legal advice**.

## License texts in this repository

- `COPYING` — GPL-2.0 (Linux/GKI common base; also the text of SukiSU-Nova's `kernel/` subtree license)
- `drivers/kernelsu/LICENSE` — GPL-2.0 (SukiSU-Nova in-kernel code)
- `LICENSES/upstream/susfs4ksu` — GPL-3.0 (susfs4ksu / SUSFS)
- `LICENSES/upstream/SukiSU-Nova` — GPL-3.0 (SukiSU-Nova project root)