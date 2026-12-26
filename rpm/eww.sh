#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: MIT
# Runs eww in the current X session. The settings apply only to eww and the programs that it starts.
G=/opt/gtk3-common
unset LIBPATH LD_LIBRARY_PATH
[ -f $G/share/gtk3-common/gtk3-common-env.sh ] && . $G/share/gtk3-common/gtk3-common-env.sh
export XDG_DATA_DIRS=${XDG_DATA_DIRS:-$G/share:/opt/freeware/share}
export GDK_BACKEND=x11 CHARSET=UTF-8 G_FILENAME_ENCODING=${G_FILENAME_ENCODING:-UTF-8}
export PATH=/opt/eww/bin:$PATH:/usr/bin:/usr/bin/X11:/usr/sbin:/opt/freeware/bin
exec /opt/eww/libexec/eww.bin "$@"
