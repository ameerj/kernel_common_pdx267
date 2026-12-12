# Xperia 1 VIII (pdx267) kernel development

Stock baseline for the Sony Xperia 1 VIII XQ-GE74 (Customized HK firmware
`73.1.A.2.100`). The device runs Android 17; its 4 KiB ARM64 kernel comes from
the Android 16 GKI line. The upstream base is
[`android16-6.12-2026-03_r59`](https://github.com/aosp-mirror-neo/kernel_common/tree/android16-6.12-2026-03_r59),
commit `202a62288cb6884f0bdcea8a8d47a1a8c4d3e143` (Google CI build `15926011`).
The `pdx267/dev` branch builds the stock kernel source, without SukiSU or
SUSFS. It does not reproduce the separate custom boot image. Device changes
belong in commits on this branch, not in a second copy as patch files.

## Build the kernel and boot image

Use x86-64 Linux (or WSL2 on its Linux filesystem) with Git, the Android
[`repo` launcher](https://source.android.com/docs/setup/download#installing-repo),
and space for the GKI tools and build outputs. Start with a dedicated empty
directory: Kleaf expects the kernel checkout to be named `common`.

```sh
mkdir pdx267-work && cd pdx267-work
git clone --single-branch --branch pdx267/dev https://github.com/ameerj/kernel_common.git common
./common/scripts/pdx267/build.sh
```

The script syncs Google's pinned build tools into the parent directory and
builds the files in **your checkout**, including uncommitted kernel edits.
It never syncs or replaces `common`. The dependency manifest comes from the
[CI build manifest](https://ci.android.com/builds/submitted/15926011/kernel_aarch64/latest/raw/manifest_15926011.xml)
(original SHA-256 `6309eb8c65a33fc8415b09d578849c88fedf237a8d7b6a51c7c71cb99e0ad38d`);
only the externally owned `common` project and the superproject were removed.

Outputs relative to the workspace:

- `bazel-bin/common/kernel_aarch64/Image` is the raw kernel.
- `out/pdx267/73.1.A.2.100/boot.img` is the **boot** partition image, not
  `init_boot` or `vendor_boot`. The build verifies its AVB hash, unpacks it,
  checks the kernel against the Kleaf output, and prints its SHA-256.

Packaging needs no Sony firmware download: this firmware uses a v4 boot header
with an empty ramdisk and command line. The 96 MiB partition size, rollback
index and boot properties come from the stock `boot.img` (SHA-256
`b4b069fb37eee18db04156cbd3b76607895d44a11fa163dc3ce780d512bb3391`).
The result has a new AVB hash footer (`algorithm NONE`), **not** Sony's
signature or the stock GKI certificates. It is for an unlocked bootloader
only. Host verification is not a device boot or vendor-module test. Keep
your own matching stock `boot.img` for recovery; do not use this output on
another variant or firmware without validating it separately.

## Upstream: how do I submit patches to Android Common Kernels?

1. BEST: Make all of your changes to upstream Linux. If appropriate, backport to the stable releases.
   These patches will be merged automatically in the corresponding common kernels. If the patch is already
   in upstream Linux, post a backport of the patch that conforms to the patch requirements below.
   - Do not send patches upstream that contain only symbol exports. To be considered for upstream Linux,
additions of `EXPORT_SYMBOL_GPL()` require an in-tree modular driver that uses the symbol -- so include
the new driver or changes to an existing driver in the same patchset as the export.
   - When sending patches upstream, the commit message must contain a clear case for why the patch
is needed and beneficial to the community. Enabling out-of-tree drivers or functionality is not
a persuasive case.

2. LESS GOOD: Develop your patches out-of-tree (from an upstream Linux point-of-view). Unless these are
   fixing an Android-specific bug, these are very unlikely to be accepted unless they have been
   coordinated with kernel-team@android.com. If you want to proceed, post a patch that conforms to the
   patch requirements below.

# Common Kernel patch requirements

- All patches must conform to the Linux kernel coding standards and pass `scripts/checkpatch.pl`
- Patches shall not break gki_defconfig or allmodconfig builds for arm, arm64, x86, x86_64 architectures
(see  https://source.android.com/setup/build/building-kernels)
- If the patch is not merged from an upstream branch, the subject must be tagged with the type of patch:
`UPSTREAM:`, `BACKPORT:`, `FROMGIT:`, `FROMLIST:`, or `ANDROID:`.
- All patches must have a `Change-Id:` tag (see https://gerrit-review.googlesource.com/Documentation/user-changeid.html)
- If an Android bug has been assigned, there must be a `Bug:` tag.
- All patches must have a `Signed-off-by:` tag by the author and the submitter

Additional requirements are listed below based on patch type

## Requirements for backports from mainline Linux: `UPSTREAM:`, `BACKPORT:`

- If the patch is a cherry-pick from Linux mainline with no changes at all
    - tag the patch subject with `UPSTREAM:`.
    - add upstream commit information with a `(cherry picked from commit ...)` line
    - Example:
        - if the upstream commit message is
```
        important patch from upstream

        This is the detailed description of the important patch

        Signed-off-by: Fred Jones <fred.jones@foo.org>
```
>- then Joe Smith would upload the patch for the common kernel as
```
        UPSTREAM: important patch from upstream

        This is the detailed description of the important patch

        Signed-off-by: Fred Jones <fred.jones@foo.org>

        Bug: 135791357
        Change-Id: I4caaaa566ea080fa148c5e768bb1a0b6f7201c01
        (cherry picked from commit c31e73121f4c1ec41143423ac6ce3ce6dafdcec1)
        Signed-off-by: Joe Smith <joe.smith@foo.org>
```

- If the patch requires any changes from the upstream version, tag the patch with `BACKPORT:`
instead of `UPSTREAM:`.
    - use the same tags as `UPSTREAM:`
    - add comments about the changes under the `(cherry picked from commit ...)` line
    - Example:
```
        BACKPORT: important patch from upstream

        This is the detailed description of the important patch

        Signed-off-by: Fred Jones <fred.jones@foo.org>

        Bug: 135791357
        Change-Id: I4caaaa566ea080fa148c5e768bb1a0b6f7201c01
        (cherry picked from commit c31e73121f4c1ec41143423ac6ce3ce6dafdcec1)
        [joe: Resolved minor conflict in drivers/foo/bar.c ]
        Signed-off-by: Joe Smith <joe.smith@foo.org>
```

## Requirements for other backports: `FROMGIT:`, `FROMLIST:`,

- If the patch has been merged into an upstream maintainer tree, but has not yet
been merged into Linux mainline
    - tag the patch subject with `FROMGIT:`
    - add info on where the patch came from as `(cherry picked from commit <sha1> <repo> <branch>)`. This
must be a stable maintainer branch (not rebased, so don't use `linux-next` for example).
    - if changes were required, use `BACKPORT: FROMGIT:`
    - Example:
        - if the commit message in the maintainer tree is
```
        important patch from upstream

        This is the detailed description of the important patch

        Signed-off-by: Fred Jones <fred.jones@foo.org>
```
>- then Joe Smith would upload the patch for the common kernel as
```
        FROMGIT: important patch from upstream

        This is the detailed description of the important patch

        Signed-off-by: Fred Jones <fred.jones@foo.org>

        Bug: 135791357
        (cherry picked from commit 878a2fd9de10b03d11d2f622250285c7e63deace
         https://git.kernel.org/pub/scm/linux/kernel/git/foo/bar.git test-branch)
        Change-Id: I4caaaa566ea080fa148c5e768bb1a0b6f7201c01
        Signed-off-by: Joe Smith <joe.smith@foo.org>
```


- If the patch has been submitted to LKML, but not accepted into any maintainer tree
    - tag the patch subject with `FROMLIST:`
    - add a `Link:` tag with a link to the submittal on lore.kernel.org
    - add a `Bug:` tag with the Android bug (required for patches not accepted into
a maintainer tree)
    - if changes were required, use `BACKPORT: FROMLIST:`
    - Example:
```
        FROMLIST: important patch from upstream

        This is the detailed description of the important patch

        Signed-off-by: Fred Jones <fred.jones@foo.org>

        Bug: 135791357
        Link: https://lore.kernel.org/lkml/20190619171517.GA17557@someone.com/
        Change-Id: I4caaaa566ea080fa148c5e768bb1a0b6f7201c01
        Signed-off-by: Joe Smith <joe.smith@foo.org>
```

- If a patch has been submitted to the community, but rejected, do NOT use the
  `FROMLIST:` tag to try to hide this fact.  Use the `ANDROID:` tag as
  described below as this must be considered as an Android-specific submission,
  not an upstream submission as the community will not accept these changes
  as-is.

## Requirements for Android-specific patches: `ANDROID:`

- If the patch is fixing a bug to Android-specific code
    - tag the patch subject with `ANDROID:`
    - add a `Fixes:` tag that cites the patch with the bug
    - Example:
```
        ANDROID: fix android-specific bug in foobar.c

        This is the detailed description of the important fix

        Fixes: 1234abcd2468 ("foobar: add cool feature")
        Change-Id: I4caaaa566ea080fa148c5e768bb1a0b6f7201c01
        Signed-off-by: Joe Smith <joe.smith@foo.org>
```

- If the patch is a new feature
    - tag the patch subject with `ANDROID:`
    - add a `Bug:` tag with the Android bug (required for android-specific features)

