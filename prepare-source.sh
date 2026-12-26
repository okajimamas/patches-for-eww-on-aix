#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: MIT
# Gets the upstream sources, checks and patches them, and makes the source archive of the package with all Rust crates.
# Usage: prepare-source.sh OUTPUT.tar.gz NEW_WORK_DIR
# Run it on Linux. Needs git, curl, sha256sum, GNU tar, gzip, xz, patch and cargo.
set -e
O=${1:?output file}; T=${2:?new work dir}; H=$(cd "$(dirname "$0")" && pwd)
[ ! -e "$T" ] || { echo "$T must not exist yet"; exit 1; }
[ -f "$H/rpm/malloc0.c" ] || { echo "rpm/malloc0.c is missing"; exit 1; }
case $O in /*) ;; *) O=$PWD/$O ;; esac
mkdir -p "$T/unused"; T=$(cd "$T" && pwd); X=$T/eww-src; mkdir -p "$X/eww" "$X/dbusmenu"
# Downloads that hang are stopped and tried again.
export GIT_HTTP_LOW_SPEED_LIMIT=1000 GIT_HTTP_LOW_SPEED_TIME=60
try() { for i in 1 2 3 4 5; do "$@" && return; sleep 3; done; return 1; }
src() { awk -v n="$1" -v c="$2" '$1==n {print $c}' "$H/sources.txt"; }
get() { curl -fsSL --connect-timeout 20 --speed-limit 1000 --speed-time 20 --retry 5 \
    -o "$T/$1.src" "$(src "$1" 3)"
  echo "$(src "$1" 2)  $T/$1.src" | sha256sum -c - >/dev/null || { echo "Wrong checksum: $1"; exit 1; }; }
C=$(src eww 2)
git init -q "$T/git-eww"; try git -C "$T/git-eww" fetch -q --depth 1 "$(src eww 3)" "$C"; git -C "$T/git-eww" archive "$C" | tar xf - -C "$X/eww"
get zbus; get dbusmenu
mkdir -p "$T/zbus"; tar xzf "$T/zbus.src" -C "$T/zbus" --strip-components=1; rm -f "$T/zbus/Cargo.lock" "$T/zbus/.cargo_vcs_info.json"
mkdir "$T/dbusmenu"; tar xf "$T/dbusmenu.src" -C "$T/dbusmenu" --strip-components=1
for d in COPYING COPYING.2.1 COPYING-GPL3 AUTHORS libdbusmenu-glib libdbusmenu-gtk; do cp -R "$T/dbusmenu/$d" "$X/dbusmenu/"; done
fix() { patch -s -f -E -p1 --no-backup-if-mismatch < "$H/patches/$1"; }
(cd "$X"; fix eww-aix.patch; fix dbusmenu-generated.patch); (cd "$T"; fix zbus-aix.patch)
mkdir "$X/eww/vendor-aix"; mv "$T/zbus" "$X/eww/vendor-aix/zbus"
for d in example example-full rpm README.md; do cp -R "$H/$d" "$X/"; done
cd "$X/eww"; cargo vendor --locked --versioned-dirs "$X/vendor" > "$T/config" 2> "$T/vendor.log"
# The crates for Windows are most of the size and never compiled here: keep only their Cargo.toml.
for d in "$X"/vendor/windows* "$X"/vendor/winapi*; do
  n=$(basename "$d"); mv "$d" "$T/unused/$n"; mkdir -p "$d/src"; : > "$d/src/lib.rs"
  cp "$T/unused/$n/Cargo.toml" "$d/"
  sed 's/"files":{[^}]*}/"files":{}/' "$T/unused/$n/.cargo-checksum.json" > "$d/.cargo-checksum.json"
done
# List of the crates that are compiled into the AIX program, and their license texts.
L=$X/licenses; mkdir -p "$L/crates"
cargo tree --locked --target powerpc64-ibm-aix -e normal,build --no-default-features --features x11 -p eww \
  --prefix none -f '{p}|{l}' | sed -e 's/ (\*)$//' -e 's/ ([^)]*)|/|/' | sort -u > "$T/tree"
tr '|' '\t' < "$T/tree" > "$L/RUST-CRATES"
cut -d'|' -f1 "$T/tree" | sed 's/ v/-/' | while read n; do
  [ -d "$X/vendor/$n" ] || continue
  find "$X/vendor/$n" -maxdepth 1 -type f | grep -iE '/(licen[sc]e|copying|unlicense|notice|copyright)[^/]*$' |
    while read f; do mkdir -p "$L/crates/$n"; cp "$f" "$L/crates/$n/"; done
  # Some crates have no license file: Cargo.toml names the license and the authors.
  [ -d "$L/crates/$n" ] || { mkdir "$L/crates/$n"; cp "$X/vendor/$n/Cargo.toml" "$L/crates/$n/"; }
done
tar --owner=0 --group=0 --numeric-owner --sort=name --mtime=@1798243200 --format=gnu -C "$T" -cf - eww-src | gzip -9n > "$O"
echo "$O is ready."
