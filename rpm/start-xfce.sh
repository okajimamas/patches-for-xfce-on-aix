#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Starts an Xfce session on $DISPLAY. The settings apply only to this session.
P=/opt/xfce; G=/opt/gtk3-common
[ -n "$DISPLAY" ] || { echo "Set DISPLAY to the X display that Xfce should use."; exit 1; }
unset LD_LIBRARY_PATH LIBPATH
# Xfce needs a locale other than C for translations. Without a UTF-8 locale GLib takes the character set from CHARSET.
case ${LC_ALL:-${LANG:-C}} in C|POSIX)
  unset LC_ALL; LANG=en_US; [ -e /usr/lib/nls/loc/EN_US.UTF-8 ] && LANG=EN_US.UTF-8; export LANG ;; esac
export CHARSET=UTF-8 G_FILENAME_ENCODING=UTF-8
[ -f $G/share/gtk3-common/gtk3-common-env.sh ] && . $G/share/gtk3-common/gtk3-common-env.sh
# Programs of other packages of this kind appear in the menu. The file .unofficial-rpm marks their folders:
# entries of other products in /opt are not picked up.
D=$P/share
for m in /opt/*/share/applications/.unofficial-rpm; do
  case $m in $P/*) ;; *) [ -f "$m" ] && D=$D:${m%/applications/*} ;; esac
done
export XDG_DATA_DIRS=$D:${XDG_DATA_DIRS:-$G/share:/opt/freeware/share}
export XDG_CONFIG_DIRS=$P/etc/xdg:$G/etc/xdg
export PATH=$P/bin:/opt/freeware/bin:/usr/bin:/usr/bin/X11:/usr/sbin
# GDBus cannot log in to the message bus on AIX without this: see gdbus-uid.c in the source package.
[ -f $P/lib/libgdbus-uid.so ] && export LDR_PRELOAD64=$P/lib/libgdbus-uid.so
export XDG_CURRENT_DESKTOP=XFCE XDG_SESSION_DESKTOP=xfce DESKTOP_SESSION=xfce XDG_MENU_PREFIX=xfce- GDK_BACKEND=x11
if [ -z "$XDG_RUNTIME_DIR" ]; then
  # A folder that another user made is not used: it holds the session sockets.
  export XDG_RUNTIME_DIR=/tmp/xfce-run-$(id -u)
  mkdir -m 700 "$XDG_RUNTIME_DIR" 2>/dev/null
  [ -d "$XDG_RUNTIME_DIR" ] && [ ! -h "$XDG_RUNTIME_DIR" ] && [ -O "$XDG_RUNTIME_DIR" ] ||
    { echo "$XDG_RUNTIME_DIR belongs to another user."; exit 1; }
fi
# libICE looks in XDG_RUNTIME_DIR, the iceauth of AIX writes to the home folder: name one file for both.
export ICEAUTHORITY=$XDG_RUNTIME_DIR/ICEauthority
# The message bus and the programs that it started end together with the session, also when the X server goes on.
exec dbus-run-session -- $P/bin/xfce4-session "$@"
