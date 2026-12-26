#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: MIT
# Builds eww (X11 only) with a static libdbusmenu, without network access. The program is WORK_DIR/target/release/eww.
# Usage: build-staged.sh SOURCE_DIR NEW_WORK_DIR [JOBS]
# GTKROOT: root of an unpacked gtk3-common-unofficial-devel (empty: installed in /).
# GTKPC: folder with .pc files that point there.
set -e
S=${1:?source dir}; W=${2:?work dir}; J=${3:-2}
[ ! -e "$W" ] || { echo "$W must not exist yet"; exit 1; }
GTK=/opt/gtk3-common; D=${GTKROOT:-}$GTK
mkdir -p "$W/pc" "$W/obj" "$W/lib" "$W/cargo"
MAPS="-ffile-prefix-map=$W=eww -ffile-prefix-map=$S=eww -ffile-prefix-map=$D=$GTK"
RMAPS="--remap-path-prefix=$W=eww --remap-path-prefix=$S=eww"
if [ "$(uname)" = AIX ]; then
  export PATH=/opt/freeware/bin:/usr/bin:/usr/sbin OBJECT_MODE=64 TMPDIR="$W/obj"
  unset LIBPATH PKG_CONFIG_PATH
  export PKG_CONFIG=/opt/freeware/bin/pkg-config
  export PKG_CONFIG_LIBDIR=$W/pc:${GTKPC:-$D/lib/pkgconfig}:/opt/freeware/lib64/pkgconfig:/opt/freeware/lib/pkgconfig:/opt/freeware/share/pkgconfig
  export CC="/opt/freeware/bin/gcc -maix64 -mcpu=power9" GTKDEV=$D/lib MALLOC0=$W/obj/malloc0.o
  export CARGO_TARGET_POWERPC64_IBM_AIX_LINKER=$S/rpm/eww-ld
  RMAPS="$RMAPS -Ctarget-cpu=pwr9"
  AR="/usr/bin/ar -X64"; NICE="nice -n 20"
  $CC -O2 $MAPS -c "$S/rpm/malloc0.c" -o $MALLOC0
  # The AIX Toolbox has gdk-pixbuf 2.35.1, the Rust crate asks for 2.36.8. It lacks only 5 functions that eww does not use
  # (a use would fail at link time), so give the crate a .pc file with the newer version.
  sed 's/^Version:.*/Version: 2.36.8/' "$($PKG_CONFIG --variable=pcfiledir gdk-pixbuf-2.0)/gdk-pixbuf-2.0.pc" > "$W/pc/gdk-pixbuf-2.0.pc"
else
  export PKG_CONFIG=pkg-config PKG_CONFIG_PATH=$W/pc CC=gcc; AR=ar NICE=
fi
B="$S/dbusmenu"
F="-O2 -fPIC -w $MAPS -DGETTEXT_PACKAGE=\"libdbusmenu\" -I$B $($PKG_CONFIG --cflags gtk+-3.0)"
for d in glib gtk; do
  objs=; U=$(echo $d | tr a-z A-Z); n=$d; [ $d != gtk ] || n=gtk3
  for c in "$B/libdbusmenu-$d"/*.c; do
    o=$W/obj/$d-$(basename "$c" .c).o; objs="$objs $o"
    $NICE $CC $F -DG_LOG_DOMAIN="\"LIBDBUSMENU-$U\"" -c "$c" -o "$o"
  done
  $AR -cr "$W/lib/libdbusmenu-$n.a" $objs
done
cat > "$W/pc/dbusmenu-glib-0.4.pc" <<X
Name: Dbusmenu
Description: dbusmenu, static, for eww
Version: 16.04.0
Requires: glib-2.0 gio-2.0 gobject-2.0
Libs: -L$W/lib -ldbusmenu-glib
Cflags: -I$B
X
sed -e 's/Requires: .*/Requires: dbusmenu-glib-0.4 gtk+-3.0/' -e 's/-ldbusmenu-glib/-ldbusmenu-gtk3 -ldbusmenu-glib/' \
  "$W/pc/dbusmenu-glib-0.4.pc" > "$W/pc/dbusmenu-gtk3-0.4.pc"
# All crates come from vendor/ in the source package.
export CARGO_HOME=$W/cargo CARGO_TARGET_DIR=$W/target RUSTFLAGS="$RMAPS"
cat > "$CARGO_HOME/config.toml" <<X
[source.crates-io]
replace-with = "vendored-sources"
[source.vendored-sources]
directory = "$S/vendor"
X
cd "$S/eww"
$NICE cargo build --release --locked --offline -j $J --no-default-features --features x11
echo ALLOK
