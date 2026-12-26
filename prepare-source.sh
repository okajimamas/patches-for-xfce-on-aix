#!/bin/sh
# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Gets the upstream sources, checks and patches them, and makes the source archive of a package.
# Usage: prepare-source.sh xfce|mousepad|terminal OUTPUT.tar.gz NEW_WORK_DIR [DOWNLOAD_DIR]
# Run it on Linux. Needs curl, sha256sum, GNU tar, gzip, bzip2, xz, patch; for xfce also autoconf, automake and libtool.
# Files that are already in DOWNLOAD_DIR are not downloaded again.
set -e
A=${1:?xfce, mousepad or terminal}; O=${2:?output file}; T=${3:?new work dir}; L=${4:-$T/download}
H=$(cd "$(dirname "$0")" && pwd)
case $A in xfce|mousepad|terminal) ;; *) echo "xfce, mousepad or terminal?"; exit 1 ;; esac
[ ! -e "$T" ] || { echo "$T must not exist yet"; exit 1; }
case $A in terminal) N=xfce4-terminal ;; *) N=$A ;; esac
case $O in /*) ;; *) O=$PWD/$O ;; esac
mkdir -p "$T" "$L"; T=$(cd "$T" && pwd); L=$(cd "$L" && pwd); X=$T/$N-src; mkdir -p "$X/src" "$X/patches"
grep "^$A " "$H/sources.txt" > "$T/list"
# Downloads that hang are stopped and tried again.
while read -r s n sum url; do
  f=$L/$(basename "$url")
  [ -f "$f" ] || { echo "== $url"; curl -fsSL --connect-timeout 20 --speed-limit 1000 --speed-time 20 --retry 5 -o "$f.part" "$url"; mv "$f.part" "$f"; }
  echo "$sum  $f" | sha256sum -c - >/dev/null || { echo "Wrong checksum: $f"; exit 1; }
  mkdir "$X/src/$n"
  case $n in
  nettle) cp "$f" "$X/src/nettle/nettle-3.10.2.tar.gz" ;; # stays packed: its tests run in the build folder
  lz4) mkdir "$T/lz4"; tar xf "$f" -C "$T/lz4" --strip-components=1; cp "$T/lz4/lib/LICENSE" "$T"/lz4/lib/lz4.[ch] "$X/src/lz4/" ;;
  *) tar xf "$f" -C "$X/src/$n" --strip-components=1 ;;
  esac
done < "$T/list"
cd "$X/src"
apply() { echo "== $(basename "$1")"; patch -s -f --no-backup-if-mismatch "$2" < "$1"; }
# The patch file covers all packages: use the parts for the sources that are here.
awk 'FNR==NR {have[$2]=1; next} /^--- a\// {split($2,q,"/"); on=(q[2] in have)} on' "$T/list" "$H/patches/xfce-aix.patch" > "$T/part.patch"
apply "$T/part.patch" -p1; cp "$H/patches/xfce-aix.patch" "$X/patches/"
cp -R "$H/compat" "$H/rpm" "$X/"
case $A in
terminal)
  for p in "$H"/patches/vte-0[12]-*.patch; do (cd vte; apply "$p" -p1); done
  apply "$H/patches/vte-03-aix-and-nettle.patch" -p1
  apply "$H/patches/xfce4-terminal-aix.patch" -p1
  cp "$H"/patches/vte-*.patch "$H"/patches/xfce4-terminal-*.patch "$X/patches/" ;;
xfce)
  apply "$H/patches/xfwm4-user-time-big-endian.patch" -p1; cp "$H/patches/xfwm4-user-time-big-endian.patch" "$X/patches/"
  cp -R "$H/overlay" "$H/etc" "$H/share" "$H/OVERLAY.md" "$X/"; cp -R "$H"/src-add/. .
  (cd libyaml; autoreconf -fi >"$T/autoreconf.log" 2>&1 || { cat "$T/autoreconf.log"; exit 1; }; rm -rf autom4te.cache) ;;
esac
tar --owner=0 --group=0 --numeric-owner --sort=name --format=gnu -C "$T" -cf - "$N-src" | gzip -9n > "$O"
echo "$O is ready."
