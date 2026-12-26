#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Starts Mousepad. The settings apply only to Mousepad.
P=/opt/mousepad; G=/opt/gtk3-common
unset LD_LIBRARY_PATH LIBPATH
export CHARSET=UTF-8 G_FILENAME_ENCODING=UTF-8
[ -f $G/share/gtk3-common/gtk3-common-env.sh ] && . $G/share/gtk3-common/gtk3-common-env.sh
export XDG_DATA_DIRS=$P/share:${XDG_DATA_DIRS:-$G/share:/opt/freeware/share}
export XDG_CONFIG_DIRS=${XDG_CONFIG_DIRS:-$G/etc/xdg}
export PATH=$P/bin:$PATH:/usr/bin:/usr/bin/X11
exec $P/libexec/mousepad.bin "$@"
