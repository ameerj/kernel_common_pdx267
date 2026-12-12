#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
set -euo pipefail

die() { printf 'pdx267: %s\n' "$*" >&2; exit 1; }
[[ $# == 0 ]] || die 'Usage: common/scripts/pdx267/build.sh'
[[ $(uname -sm) == 'Linux x86_64' ]] || die 'Use an x86-64 Linux host.'
command -v repo >/dev/null || die 'Install the Android repo launcher and add it to PATH.'

src=$(cd -- "$(dirname -- "$0")/../.." && pwd -P)
[[ $(basename -- "$src") == common ]] || die 'Clone the kernel as common/ in a dedicated workspace.'
cd -- "$src/.."
manifest="$src/scripts/pdx267/dependencies.xml"

if [[ ! -e .repo ]]; then
    [[ -z $(find . -mindepth 1 -maxdepth 1 ! -name common -print -quit) ]] ||
        die 'The parent directory must be empty except for common/ on the first run.'
    repo init --standalone-manifest --depth=1 --no-use-superproject -u "file://$manifest"
fi
cmp -s "$manifest" .repo/manifests/default.xml ||
    die 'This workspace has a different manifest. Use a fresh dedicated workspace.'
[[ ! -e .repo/local_manifests && ! -e .repo/local_manifest.xml ]] ||
    die 'Local manifest overrides are not supported in this pinned workspace.'
repo sync -c --no-tags --no-clone-bundle --fail-fast -j4

tools/bazel build --config=fast //common:kernel_aarch64
image=bazel-bin/common/kernel_aarch64/Image
[[ -s $image ]] || die 'Kleaf did not produce the ARM64 Image.'
dest="$PWD/out/pdx267/73.1.A.2.100"
mkdir -p -- "$dest"
work=$(mktemp -d -- "$dest/.pack.XXXXXXXX")
trap 'rm -rf -- "$work"' EXIT
"$src/scripts/extract-ikconfig" "$image" > "$work/config"
grep -qx 'CONFIG_ARM64_4K_PAGES=y' "$work/config" || die 'Image does not use 4 KiB pages.'

boot="$work/boot.img"
avb=prebuilts/kernel-build-tools/linux_musl-x86/bin/avbtool
partition_size=100663296
python3 tools/mkbootimg/mkbootimg.py --header_version 4 --kernel "$image" --output "$boot"
# The boot descriptor describes the GKI (OS version 16), not the Android 17 userspace.
salt=$(sha256sum < "$image" | cut -c1-64)
"$avb" add_hash_footer --image "$boot" --partition_name boot --partition_size "$partition_size" \
    --algorithm NONE --hash_algorithm sha256 --salt "$salt" --rollback_index 1793491200 \
    --prop com.android.build.boot.os_version:16 \
    --prop com.android.build.boot.security_patch:2026-11-01 \
    --prop com.android.build.boot.fingerprint:Sony/pdx267/pdx267:16/BQ2A.251110.001-BP2A.250605.031.A3/CHIKUGO-1.1.0-REL-261011-0741:user/release-keys

"$avb" verify_image --image "$boot"
python3 tools/mkbootimg/unpack_bootimg.py --boot_img "$boot" --out "$work/unpacked" >/dev/null
cmp -- "$image" "$work/unpacked/kernel" || die 'Packaged kernel differs from the Kleaf output.'
[[ ! -s $work/unpacked/ramdisk ]] || die 'Unexpected ramdisk in boot.img.'
[[ $(stat -c %s -- "$boot") == "$partition_size" ]] || die 'Incorrect boot.img partition size.'
mv -fT -- "$boot" "$dest/boot.img"
printf 'Raw kernel: %s/%s\n' "$PWD" "$image"
sha256sum -- "$dest/boot.img"
