# Xfce 4.20 for AIX

An unofficial port of the [Xfce](https://www.xfce.org) desktop, the text editor
[Mousepad](https://docs.xfce.org/apps/mousepad/start) and [Xfce Terminal](https://docs.xfce.org/apps/xfce4-terminal/start)
to IBM AIX 7.3 on Power, 64-bit, X11 only. It is not made, endorsed or supported by the Xfce or GNOME projects or by IBM.

This is part of a personal project to port modern software to AIX, using AI. The full list is at [porting-to-aix-with-ai](https://github.com/okajimamas/porting-to-aix-with-ai).

## Why this exists

I like AIX, and it made me sad that there is not a single supported web browser for it. So I decided to see modern software
running on AIX, using AI.

This is an experimental project, not a polished or production-ready port, and it has only been tested lightly. If you use
AIX, I hope it saves you some time.

## Credits

Thank you to the people who wrote this software. As their own files name them:

- **Xfce:** Olivier Fourdan, Benedikt Meurer, Jasper Huijsmans, Brian Tarricone, Jannis Pohlmann, Nick Schermer, Stephan
  Arts, Sean Davis, Simon Steinbeiß, Gaël Bonithon and many others.
- **Mousepad:** Erik Harrison, Nick Schermer, Benedikt Meurer, Matthew Brush, Gaël Bonithon and others.
- **Xfce Terminal:** Benedikt Meurer, Francois Le Clainche, Nick Schermer, Igor Zakharov, Sergios-Anestis Kefalidis and
  others.
- **VTE:** Christian Persch, Egmont Koblinger and others. **GtkSourceView:** Christian Hergert and others.
- **Smaller libraries:** the authors named in the table under License.
- **Pictures:** the artists named in `OVERLAY.md`.

The credit for the software belongs to them. This repository only holds the differences that AIX needs. Mistakes in
these changes are ours: please report problems on AIX here, not to the original projects.

## How this was made

- **Written by others:** all upstream sources, the patches `vte-01-*` and `vte-02-*` (Christian Persch, unchanged), the
  pictures, `share/pnp.ids`, and `daemon()` in `compat/compat.c`, which follows BSD.
- **Written by [Claude Code](https://claude.com/claude-code)**, the AI coding tool of Anthropic: the other patches, the
  scripts, the recipes, `rpm/malloc0.c`, `compat/gdbus-uid.c` and this text. okajimamas directed the work.

Only source is published here: patches and build recipes. There are no built packages. There is no warranty of any kind.

The upstream sources are downloaded from their public place and checked
against `sources.txt`.

## Contents

| Path | What it is |
|---|---|
| `patches/xfce-aix.patch` | changes to Xfce, Mousepad, GtkSourceView and smaller libraries |
| `patches/xfwm4-user-time-big-endian.patch` | fix for the window manager on 64-bit big-endian systems |
| `patches/vte-*.patch`, `patches/xfce4-terminal-aix.patch` | changes to VTE 0.76.0 and xfce4-terminal 1.1.5 |
| `sources.txt` | versions, addresses and checksums of the upstream sources |
| `prepare-source.sh` | downloads, checks and patches the sources, and makes the source archive of a package |
| `rpm/` | spec files, build scripts and start scripts for Xfce, Mousepad and Xfce Terminal |
| `rpm/malloc0.c` | makes `malloc(0)` return a pointer, as these programs expect |
| `compat/` | `daemon()`, and the login of GLib to D-Bus on AIX |
| `overlay/`, `src-add/` | pictures of Xfce as PNG, see `OVERLAY.md` |

## What changed for AIX

- Names that are macros in the AIX headers (`func_data`) are renamed; `daemon()`, which AIX does not have, is added.
- The desktop works without file monitoring, which GLib does not have on AIX. Changes that other programs make to files
  show after a refresh.
- GLib cannot tell D-Bus the user on AIX. `compat/gdbus-uid.c` is preloaded into the session and corrects that one line;
  the message bus still checks the user itself.
- The window manager read the time of the last user action as 0 on 64-bit big-endian systems. This is fixed.
- Pictures are PNG, because gdk-pixbuf of the AIX Toolbox cannot read SVG.
- VTE encrypts the scrollback with Nettle (AES-256-GCM), so that GnuTLS is not needed.
- `patches/vte-01-*` and `vte-02-*` are the upstream fix for CVE-2024-37535, by Christian Persch, unchanged.

Not included: volume and battery, network manager, SVG icons. Screen locking was not tested.
CJK text needs a CJK font, for example Noto Sans CJK.

## Build

1. On Linux: `./prepare-source.sh xfce xfce-src.tar.gz work` (or `mousepad`, or `terminal`).
2. On AIX, with the archive in `SOURCES`: `rpmbuild --define "_topdir $PWD" -bb rpm/xfce-unofficial.spec` (or
   `mousepad-unofficial.spec`, or `xfce4-terminal-unofficial.spec`).

You need AIX 7.3 TL4 on POWER9 or later, and from the AIX Toolbox gcc, meson, ninja, gmake, pkg-config, m4, bash, python3,
glib2, gdk-pixbuf and dbus; for Xfce Terminal also g++, pcre2 and fribidi. The packages install to `/opt/xfce`,
`/opt/mousepad` and `/opt/xfce4-terminal`. Xfce Terminal brings its own copies of three Xfce libraries and works without Xfce.

The recipes use a shared GTK 3 package, `gtk3-common-unofficial` in `/opt/gtk3-common`, from
[patches-for-gtk3-on-aix](https://github.com/okajimamas/patches-for-gtk3-on-aix). If it is unpacked elsewhere, add `--define
"gtkroot DIR" --define "gtkpc DIR"` to `rpmbuild`: `DIR/opt/gtk3-common` for the first, and the folder with its `.pc` files
for the second. The scripts expect the same layout.

Start: `DISPLAY=:N /opt/xfce/bin/start-xfce` on an X server without another window manager. See `rpm/README.AIX`.

## Tested

Built from the same patched sources on POWER11 and used on POWER10, both with AIX 7.3 TL4: starting, starting programs from the
menus, opening a terminal and logging out.
The recipes in this repository were then built on POWER11 as well, and Xfce, Mousepad and Xfce Terminal started.

## License

Each patch keeps the license of the files it changes. The origin and license of every part are listed below. Corrections
are welcome: please open an issue.

**Upstream sources** (not included; `sources.txt` has their addresses). Where a part has files under different licenses,
all of them are named.

| Part | Author | License |
|---|---|---|
| garcon | see its `AUTHORS` | LGPL-2.0-or-later |
| exo | see its `AUTHORS` | LGPL-2.0-or-later; the program `exo-open` GPL-2.0-or-later; `abicheck.sh` GPL-2.0-only |
| libxfce4util, libxfce4ui | see their `AUTHORS` | LGPL-2.0-or-later, GPL-2.0-or-later; `abicheck.sh.in` GPL-2.0-only |
| xfdesktop | see its `AUTHORS`; pictures: see `OVERLAY.md` | GPL-2.0-or-later; background pictures CC-BY-SA-4.0 |
| libxfce4windowing | Brian Tarricone, Gaël Bonithon | LGPL-2.1-or-later; Wayland protocol files HPND-sell-variant, MIT |
| xfce4-panel | see its `AUTHORS` | GPL-2.0-or-later, LGPL-2.1-or-later |
| xfce4-settings | see its `AUTHORS` | GPL-2.0-or-later, GPL-2.0-only, LGPL-2.0-or-later, MIT; a Wayland protocol file HPND-sell-variant |
| xfce4-session | see its `AUTHORS`; part of `xfsm-legacy.c`: Matthias Ettrich | GPL-2.0-or-later, GPL-2.0-only; that part MIT |
| xfconf | Brian Tarricone, Stephan Arts | LGPL-2.0-only, GPL-2.0-only, GPL-2.0-or-later |
| xfwm4 | Olivier Fourdan and others | GPL-2.0-or-later |
| xfce4-appfinder, Mousepad | see their `AUTHORS` | GPL-2.0-or-later |
| xfce4-terminal | see its `AUTHORS` | GPL-2.0-or-later; `terminal-regex.h` GPL-3.0-or-later |
| VTE | Christian Persch, Egmont Koblinger and others; parts from xterm: Ross Combs, Thomas E. Dickey | LGPL-3.0-or-later; a few files MIT, LGPL-2.1-or-later or GPL-3.0-or-later; the parts from xterm under its own MIT-style license (`COPYING.XTERM`); a test file CC-BY-4.0 |
| GtkSourceView | Christian Hergert and others | LGPL-2.1-or-later; a few language files LGPL-2.0-or-later; `rust.lang` is based on a file under Apache-2.0 or MIT |
| libwnck | Havoc Pennington, Vincent Untz and others | LGPL-2.0-or-later |
| startup-notification | Havoc Pennington, Julien Danjou | MIT; `sn-util.c` LGPL-2.0-or-later |
| libdisplay-info | the libdisplay-info contributors | MIT |
| LZ4 1.10.0 (`lz4.c`, `lz4.h`) | Yann Collet | BSD-2-Clause |
| Nettle 3.10.2 | Niels Möller and others | LGPL-3.0-or-later or GPL-2.0-or-later; `getopt*` LGPL-2.1-or-later |
| libyaml | Kirill Simonov, Ingy döt Net | MIT |
| xcb-util | Bart Massey, Ian Osgood, Jamey Sharp, Josh Triplett, Julien Danjou | MIT |
| libXres | Mark Vojkovich, XFree86 | MIT |
| libXpresent | Keith Packard; Oracle | HPND-sell-variant, MIT |

**In this repository**

| Part | Origin and author | License |
|---|---|---|
| `patches/xfce-aix.patch` | this project: okajimamas, written with Claude Code | each part as the file that it changes |
| `patches/xfwm4-user-time-big-endian.patch`, `patches/xfce4-terminal-aix.patch` | this project: okajimamas, written with Claude Code | GPL-2.0-or-later |
| `patches/vte-01-*`, `patches/vte-02-*` | VTE, unchanged: Christian Persch | LGPL-3.0-or-later |
| `patches/vte-03-*` | this project: okajimamas, written with Claude Code | LGPL-3.0-or-later |
| `compat/compat.c` (`daemon()`) | follows `daemon.c` of 4.4BSD and OpenBSD: Copyright 1990, 1993 The Regents of the University of California | BSD-3-Clause, see `compat/COPYING.daemon` |
| `compat/gdbus-uid.c`, `rpm/malloc0.c` | this project: Copyright 2026 okajimamas, written with Claude Code | MIT |
| `overlay/`, `src-add/` | pictures of Xfce, converted to PNG: the artists in `OVERLAY.md` | as listed in `OVERLAY.md` |
| `etc/` | this project: okajimamas, written with Claude Code; `xsettings.xml` is based on the default file of xfce4-settings | GPL-2.0-or-later |
| `rpm/desktop-browser.desktop` | based on the helper files of xfce4-settings, changed with Claude Code | GPL-2.0-or-later |
| `share/pnp.ids` | [hwdata](https://github.com/vcrhonek/hwdata) | GPL-2.0-or-later or XFree86 1.0 |
| the rest of `rpm/`, `prepare-source.sh` | this project: Copyright 2026 okajimamas, written with Claude Code | GPL-2.0-or-later |

**Xfce Terminal and version 3:** because of `terminal-regex.h`, a built `xfce4-terminal` as a whole falls under GPL version 3
or later. It links `libxfconf`, whose files are LGPL version 2 only; section 3 of that license allows a newer version of the
GPL instead. The parts of xfconf under GPL version 2 only, `xfconfd` and `xfconf-query`, are separate programs. None of our
patches changes these files.

The license texts are in `LICENSES/`.
