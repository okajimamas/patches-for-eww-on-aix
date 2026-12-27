# eww for AIX

An unofficial port of [eww](https://github.com/elkowar/eww) (ElKowar's wacky widgets) to IBM AIX 7.3 on Power, X11 only.
It is not made, endorsed or supported by the eww authors or by IBM.

This is part of a personal project to port modern software to AIX, using AI. The full list is at [porting-to-aix-with-ai](https://github.com/okajimamas/porting-to-aix-with-ai).

## Why this exists

I like AIX, and it made me sad that there is not a single supported web browser for it. So I decided to see modern software
running on AIX, using AI.

This is an experimental project, not a polished or production-ready port, and it has only been tested lightly. If you use
AIX, I hope it saves you some time.

## Credits

Thank you to the people who wrote this software:

- **eww:** [elkowar](https://github.com/elkowar) (ElKowar) and the eww contributors.
- **zbus:** Zeeshan Ali Khan and others.
- **libdbusmenu:** Ted Gould, Aurélien Gâteau and others at Canonical.
- **Rust crates:** their many authors; `prepare-source.sh` collects their licenses.

The credit for the software belongs to them. This repository only holds the differences that AIX needs. Mistakes in
these changes are ours: please report problems on AIX here, not to the original projects.

## How this was made

The upstream sources are written by the people above. The files in `dbusmenu-generated.patch` are
generated from the sources of libdbusmenu. The other patches, the scripts, the recipe, the examples, `rpm/malloc0.c` and
this text were written by [Claude Code](https://claude.com/claude-code), the AI coding tool of Anthropic. okajimamas
directed the work.

Only source is published here: patches and build recipes. There are no built packages. There is no warranty of any kind.

The upstream sources are downloaded from their public place and checked.

## Contents

| Path | What it is |
|---|---|
| `patches/eww-aix.patch` | changes to eww, commit `48f5aa8` (2026-07-17) |
| `patches/zbus-aix.patch` | changes to the crate zbus 3.15.2 |
| `patches/dbusmenu-generated.patch` | generated files of libdbusmenu 18.10, which is linked statically |
| `sources.txt`, `prepare-source.sh` | addresses and checksums; makes the source archive with all Rust crates |
| `rpm/` | spec file, build script and start script |
| `example/` | a system monitor: clock, CPU, memory, disk, one square per logical CPU, network |
| `example-full/` | a larger one: also CPU history, memory parts, top programs, disk transfer, paging space |

## What changed for AIX

- CPU, memory, disk and network values come from libperfstat, mntctl and statvfs. There are no temperature or battery
  values.
- `EWW_CPU.avg` is user + sys as a share of all cores, as in lparstat and the CPU graph of nmon. `used_cores` and
  `entitled` are UsedCPU and EntitledCPU of nmon. A core counts as used in full even if one of its threads works, so that
  share is higher.
- `EWW_RAM` also has `process_mem`, `system_mem` and `file_cache_mem`. `used_mem` leaves out memory that AIX can free at
  once, mostly file cache; "% Used" in nmon includes it.
- `EWW_ACTIVITY` is new: disk transfer and the programs that use the most CPU.
- `EWW_DISK` lists local file systems only (JFS, JFS2, CD-ROM).
- zbus sends its messages without file descriptor passing.
- A window that the window manager puts elsewhere, for example below a panel, no longer keeps both of them busy.
- A slow first window no longer starts a second daemon, and the space reserved for bars is right on big-endian machines.
- nix, mio, libc, byteorder and signal-hook-registry are newer versions that support AIX.

## Build

1. On Linux: `./prepare-source.sh eww-src.tar.gz work`.
2. On AIX, with the archive in `SOURCES`: `rpmbuild --define "_topdir $PWD" -bb rpm/eww-unofficial.spec`. This needs no
   network.

You need AIX 7.3 TL4 on POWER9 or later, IBM Open SDK for Rust, the fileset `libunwind.rte`, and from the AIX Toolbox gcc,
pkg-config, glib2 and gdk-pixbuf. The package installs to `/opt/eww`.

The recipe uses a shared GTK 3 package, `gtk3-common-unofficial` in `/opt/gtk3-common`, from
[patches-for-gtk3-on-aix](https://github.com/okajimamas/patches-for-gtk3-on-aix). If it is unpacked elsewhere, add `--define
"gtkroot DIR" --define "gtkpc DIR"` to `rpmbuild`: `DIR/opt/gtk3-common` for the first, and the folder with its `.pc` files
for the second. The scripts expect the same layout.

## Use

CJK text needs a CJK font, for example Noto Sans CJK.

    /opt/eww/bin/eww -c /opt/eww/share/examples/monitor open monitor
    /opt/eww/bin/eww -c /opt/eww/share/examples/monitor kill

Windows that should stay above the Xfce desktop need `:wm-ignore false :windowtype "utility"`. Rounded or transparent
windows need the compositor of the window manager; without it the corners are black.

## Tested

Built from the same patched sources on POWER11 and started on POWER10, both with AIX 7.3 TL4. The longest run was 27 minutes.
The recipe in this repository was then built on POWER11 as well, and eww started.

## License

Each patch keeps the license of the files it changes. The origin and license of every part are listed below. Corrections
are welcome: please open an issue.

| Part | Origin | Author | License |
|---|---|---|---|
| eww (not included) | [elkowar/eww](https://github.com/elkowar/eww) | Copyright 2020 ElKowar | MIT |
| zbus 3.15.2 (not included) | [crates.io](https://crates.io/crates/zbus/3.15.2) | Zeeshan Ali Khan and others | MIT |
| libdbusmenu 18.10 (not included) | source archive of Ubuntu, see `sources.txt` | Canonical Ltd.: Ted Gould, Aurélien Gâteau and others | LGPL-2.1-only or LGPL-3.0-only |
| other Rust crates (not included) | crates.io | see `licenses/` in the archive that `prepare-source.sh` makes | mostly MIT and Apache-2.0, each crate its own; the four `dbusmenu-*` crates LGPL-3.0-only, `notify` CC0-1.0, `target-lexicon` Apache-2.0 WITH LLVM-exception, `unicode-ident` also Unicode-DFS-2016 |
| `patches/eww-aix.patch`, `patches/zbus-aix.patch` | this project | Copyright 2026 okajimamas, written with Claude Code | MIT |
| `patches/dbusmenu-generated.patch` | files that the build of libdbusmenu generates: output of glib-genmarshal and glib-mkenums, and `dbus-menu-clean.xml*`, made from its `dbus-menu.xml` | Copyright 2009 Canonical Ltd.: Ted Gould, Aurélien Gâteau | LGPL-2.1-only or LGPL-3.0-only |
| `rpm/`, `prepare-source.sh`, `example/`, `example-full/` | this project | Copyright 2026 okajimamas, written with Claude Code | MIT |

The license texts are in `LICENSE` and `LICENSES/`.
