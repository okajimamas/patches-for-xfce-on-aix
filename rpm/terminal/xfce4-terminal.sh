#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Starts Xfce Terminal. The settings apply only to it and to the programs that are started in it.
P=/opt/xfce4-terminal; G=/opt/gtk3-common
unset LD_LIBRARY_PATH LIBPATH
# The terminal works in UTF-8, so the shell in it needs a UTF-8 locale: take the one of the same language if it is
# installed (on AIX JA_JP is UTF-8, ja_JP is EUC). Without one, only ASCII text is safe in the shell.
c=${LC_ALL:-${LC_CTYPE:-${LANG:-C}}}
case $c in
*UTF-8|*utf8|[ABCDEFGHIJKLMNOPQRSTUVWXYZ][ABCDEFGHIJKLMNOPQRSTUVWXYZ]_[ABCDEFGHIJKLMNOPQRSTUVWXYZ][ABCDEFGHIJKLMNOPQRSTUVWXYZ]) ;;
*) case $c in C|POSIX) n=EN_US ;; *) n=$(echo "${c%%[.@]*}" | tr abcdefghijklmnopqrstuvwxyz ABCDEFGHIJKLMNOPQRSTUVWXYZ) ;; esac
  if [ -e "/usr/lib/nls/loc/$n.UTF-8" ]; then
    unset LC_ALL LC_CTYPE LC_COLLATE LC_MESSAGES LC_MONETARY LC_NUMERIC LC_TIME; LANG=$n.UTF-8; export LANG
  else
    # Translations need a locale other than C.
    case $c in C|POSIX) unset LC_ALL LC_CTYPE; LANG=en_US; export LANG ;; esac
  fi ;;
esac
export CHARSET=UTF-8 G_FILENAME_ENCODING=UTF-8
[ -f $G/share/gtk3-common/gtk3-common-env.sh ] && . $G/share/gtk3-common/gtk3-common-env.sh
export XDG_DATA_DIRS=$P/share:${XDG_DATA_DIRS:-$G/share:/opt/freeware/share}
export XDG_CONFIG_DIRS=${XDG_CONFIG_DIRS:-$G/etc/xdg}
export PATH=$PATH:/usr/bin:/usr/bin/X11
# "monospace" must be a font with fixed width, also in a Japanese locale: see fonts.conf.
[ -z "$FONTCONFIG_FILE" ] && [ -r /opt/freeware/etc/fonts/fonts.conf ] && export FONTCONFIG_FILE=$P/share/xfce4-terminal/fonts.conf
# GDBus cannot log in to the message bus on AIX without this: see gdbus-uid.c in the source package.
# The terminal takes it out of the environment of the shell.
[ -f $P/lib/libgdbus-uid.so ] && export LDR_PRELOAD64=$P/lib/libgdbus-uid.so
# The settings are kept by xfconfd, which needs a message bus. In a desktop session there is one; else start one that
# ends with the terminal.
if [ -z "$DBUS_SESSION_BUS_ADDRESS" ] && [ -x /opt/freeware/bin/dbus-run-session ]; then
  exec /opt/freeware/bin/dbus-run-session --dbus-daemon=/opt/freeware/bin/dbus-daemon -- $P/libexec/xfce4-terminal "$@"
fi
exec $P/libexec/xfce4-terminal "$@"
