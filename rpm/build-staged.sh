#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Builds Xfce 4.20 for /opt/xfce, Mousepad for /opt/mousepad, or Xfce Terminal for /opt/xfce4-terminal, without writing to /opt.
# Usage: build-staged.sh xfce|mousepad|xfce4-terminal SOURCE_DIR NEW_WORK_DIR NEW_STAGING_ROOT [JOBS]
# GTKROOT: root of an unpacked gtk3-common-unofficial-devel (empty: installed in /).
# GTKPC: folder with .pc files that point there.
set -e
A=${1:?xfce, mousepad or xfce4-terminal}; S=${2:?source dir}; W=${3:?work dir}; R=${4:?staging root}; J=${5:-2}
case $A in xfce|mousepad|xfce4-terminal) ;; *) echo "xfce, mousepad or xfce4-terminal?"; exit 1 ;; esac
[ ! -e "$W" ] && [ ! -e "$R" ] || { echo "$W and $R must not exist yet"; exit 1; }
GTK=/opt/gtk3-common; D=${GTKROOT:-}$GTK
P=/opt/$A; I=$R$P
export APPLIB=$P/lib STAGELIB=$I/lib GTKLIB=$GTK/lib GTKDEV=$D/lib MALLOC0=
export MAPS="-ffile-prefix-map=$W=$A -ffile-prefix-map=$S=$A -ffile-prefix-map=$I=$P -ffile-prefix-map=$D=$GTK"
PCS=$W/pc
mkdir -p "$W/logs" "$W/obj" "$W/la" "$PCS" "$I/include" "$I/lib" "$I/share"
export CC=$S/rpm/gcc-staged CXX=$S/rpm/g++-staged CFLAGS="-O2 -pthread" CXXFLAGS="-O2 -pthread" ac_cv_ld_z_defs=no
case $(uname) in AIX)
  export PATH=$I/bin:$D/bin:/opt/freeware/bin:/usr/bin:/usr/sbin:/usr/bin/X11 OBJECT_MODE=64
  export CPPFLAGS="-I$I/include -I$D/include -I/opt/freeware/include" LDFLAGS="-L/opt/freeware/lib64 -L/opt/freeware/lib"
  unset LIBPATH PKG_CONFIG_PATH
  export PKG_CONFIG=/opt/freeware/bin/pkg-config M4=/opt/freeware/bin/m4
  export PKG_CONFIG_LIBDIR=$PCS:${GTKPC:-$D/lib/pkgconfig}:/opt/freeware/lib64/pkgconfig:/opt/freeware/lib/pkgconfig:/opt/freeware/share/pkgconfig
  export CONFIG_SHELL=/opt/freeware/bin/bash; [ -x $CONFIG_SHELL ] || CONFIG_SHELL=/bin/sh
  # The C library of AIX has no daemon().
  for o in rpm/malloc0 compat/compat; do
    /opt/freeware/bin/gcc -maix64 -mcpu=power9 -O2 $MAPS -c "$S/$o.c" -o "$W/obj/$(basename $o).o"
    MALLOC0="$MALLOC0 $W/obj/$(basename $o).o"
  done
  export MALLOC0CXX=$W/obj/malloc0.o
  MAKE=gmake; NICE="nice -n 20"; ARX=-X64 ;;
*) export PATH=$I/bin:$PATH PKG_CONFIG=pkg-config PKG_CONFIG_PATH=$PCS LD_LIBRARY_PATH=$STAGELIB CPPFLAGS=-I$I/include; CONFIG_SHELL=/bin/sh; MAKE=make; NICE=; ARX= ;;
esac
NOREGEN="ACLOCAL=: AUTOCONF=: AUTOMAKE=: AUTOHEADER=:"
start() { n=$1
  mkdir "$W/$n"; cp -Rp "$S/src/$n/." "$W/$n/"; cd "$W/$n"; echo "== $n"; }
step() { l=$W/logs/$n-$1.log; shift; $NICE "$@" >"$l" 2>&1 || { echo "FAILED: $n, see $l"; tail -30 "$l"; exit 1; }; }
# The next part must find this one in the staging root: no .la files (they name /opt), and .pc files that point there.
staged() { find "$I/lib" -name '*.la' | while read f; do mv "$f" "$W/la/"; done
  for f in "$I"/lib/pkgconfig/*.pc "$I"/share/pkgconfig/*.pc; do [ -f "$f" ] && sed "s,$P,$I,g" "$f" > "$PCS/$(basename "$f")"; done; : ; }
auto() { start "$1"; shift
  step configure $CONFIG_SHELL ./configure --prefix="$P" --disable-static --enable-shared "$@"
  step make $MAKE -j$J $NOREGEN; step install $MAKE $NOREGEN DESTDIR="$R" install; modules; staged; }
mes() { start "$1"; shift
  step configure meson setup build --prefix="$P" --libdir=lib --buildtype=release --wrap-mode=nodownload "$@"
  step make ninja -C build -j$J; step install env DESTDIR="$R" meson install -C build --no-rebuild; relink; staged; }
# On AIX, meson removes the library search path when it installs: copy the files as they were linked.
relink() { [ "$(uname)" = AIX ] || return 0
  meson introspect build --targets > "$W/targets.json"
  /opt/freeware/bin/python3 -I -c 'import json,sys
for t in json.load(open(sys.argv[1])):
    if t.get("installed") and t["type"] in ("executable","shared library","shared module"):
        # A shared library is an archive on AIX, and meson does not name its place.
        for a,b in zip(t["filename"],t["install_filename"]): print(a+"\t"+sys.argv[2]+(b or sys.argv[3]+"/lib/"+a.split("/")[-1]))' "$W/targets.json" "$R" "$P" > "$W/targets"
  while IFS="$(printf '\t')" read a b; do [ -f "$a" ] && [ -f "$b" ] && cp "$a" "$b"; done < "$W/targets"; : ; }
# AIX libtool may install a dlopen module only as an archive; gmodule and the panel look for .so files.
modules() { [ "$(uname)" = AIX ] || return 0
  for a in "$I"/lib/xfce4/panel/plugins/lib*.a "$I"/lib/gtk-3.0/modules/lib*.a; do
    [ -f "$a" ] || continue
    if [ ! -e "${a%.a}.so" ]; then
      m=$(ar -X64 t "$a" | head -1); (cd "$W/obj" && ar -X64 x "$a" "$m" && mv "$m" "${a%.a}.so" && chmod 755 "${a%.a}.so"); fi
    mv "$a" "$W/la/"; done; }
# Login to D-Bus: see gdbus-uid.c.
uidlib() { [ "$(uname)" = AIX ] || return 0
  /opt/freeware/bin/gcc -maix64 -mcpu=power9 -O2 $MAPS -shared -static-libgcc -Wl,-bE:"$S/compat/send.exp" -Wl,-blibpath:/usr/lib:/lib -o "$I/lib/libgdbus-uid.so" "$S/compat/gdbus-uid.c"; }
XF="--disable-visibility --disable-gtk-doc --disable-debug --disable-introspection --disable-vala"
if [ $A = mousepad ]; then
  mes  gtksourceview -Dgir=false -Dvapi=false
  mes  mousepad -Dgtksourceview4=enabled -Dkeyfile-settings=true -Dpolkit=disabled -Dgspell-plugin=disabled -Dshortcuts-plugin=disabled
elif [ $A = xfce4-terminal ]; then
  # Two small static libraries. They stay in the work folder, only VTE uses them.
  T=$W/static; mkdir -p "$T/include" "$T/lib"
  n=lz4; mkdir "$W/$n"; cd "$W/$n"; echo "== $n"   # the Toolbox has the library but no header
  step make $CC -O2 -fPIC -c "$S/src/lz4/lz4.c" -o lz4.o; ar $ARX -rc "$T/lib/liblz4.a" lz4.o; cp "$S/src/lz4/lz4.h" "$T/include/"
  n=nettle; mkdir "$W/$n"; cd "$W/$n"; echo "== $n"  # AES-GCM for the scrollback that VTE keeps in a temporary file
  gzip -dc "$S"/src/nettle/nettle-3.10.2.tar.gz | tar xf -; cd nettle-3.10.2
  step configure $CONFIG_SHELL ./configure --prefix="$T" --libdir="$T/lib" --disable-public-key --disable-assembler --disable-shared --disable-documentation --disable-openssl
  step make $MAKE -j$J; step check $MAKE -j$J check; step install $MAKE install
  printf 'Name: liblz4\nDescription: LZ4 (static)\nVersion: 1.10.0\nLibs: %s\nCflags: -I%s\n' "$T/lib/liblz4.a" "$T/include" > "$PCS/liblz4.pc"
  printf 'Name: nettle\nDescription: Nettle (static)\nVersion: 3.10.2\nLibs: %s\nCflags: -I%s\n' "$T/lib/libnettle.a" "$T/include" > "$PCS/nettle.pc"
  # Own copies of three Xfce libraries: the terminal also works without the package xfce-unofficial.
  auto libxfce4util $XF
  auto xfconf $XF --disable-gsettings-backend
  auto libxfce4ui $XF --disable-startup-notification --disable-glibtop --disable-gudev --disable-gladeui2 --disable-epoxy
  mes  vte -Dgtk3=true -Dgtk4=false -Dgir=false -Dvapi=false -Dglade=false -Ddocs=false -D_systemd=false -D_b_symbolic_functions=false -Dgnutls=false -Dnettle=true -Dicu=false
  mes  xfce4-terminal -Dman=false -Dx11=enabled -Dwayland=disabled -Dgtk-layer-shell=disabled -Dlibutempter=disabled
  uidlib
else
  auto libXres
  auto libXpresent
  auto xcb-util
  auto startup-notification
  auto libxfce4util $XF
  auto xfconf $XF --disable-gsettings-backend
  auto libxfce4ui $XF --enable-startup-notification --disable-glibtop --disable-gudev --disable-gladeui2 --disable-epoxy
  mes  libwnck -Dintrospection=disabled -Dstartup_notification=enabled -Dinstall_tools=false
  mes  libdisplay-info -Dpnp_ids="$S/share/pnp.ids" --default-library=static
  auto libxfce4windowing $XF --enable-x11 --disable-wayland
  auto garcon $XF
  auto exo $XF
  auto xfwm4 $XF --enable-startup-notification --enable-compositor --enable-xsync --enable-xi2 --enable-xpresent --enable-randr --disable-epoxy
  auto xfce4-panel $XF --enable-x11 --disable-wayland --disable-dbusmenu-gtk3
  auto xfce4-settings $XF --enable-xrandr --enable-xcursor --disable-libnotify --disable-libxklavier --disable-xorg-libinput --disable-upower-glib --disable-colord --enable-pluggable-dialogs --enable-x11 --disable-wayland
  # iceauth is needed at run time to authorize session clients
  auto xfce4-session $XF --disable-polkit --enable-x11 --disable-wayland
  # Its test programs must use this library, not the older one of the Toolbox.
  (LDFLAGS="-L$W/libyaml/src/.libs $LDFLAGS"; auto libyaml)
  auto xfdesktop $XF --disable-thunarx --disable-notifications --with-default-backdrop-filename="$P/share/backgrounds/xfce/xfce-x.png" --enable-desktop-icons --enable-x11 --disable-wayland
  auto xfce4-appfinder $XF
  uidlib
fi
echo ALLOK
