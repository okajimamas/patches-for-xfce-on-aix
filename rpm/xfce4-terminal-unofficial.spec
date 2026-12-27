# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Unofficial AIX package of Xfce Terminal. Same layout as btop-unofficial and pcmanfm-unofficial.
# Binary: rpmbuild --define "_topdir ABSOLUTE_DIR" [--define "gtkroot DIR" --define "gtkpc DIR"] -bb xfce4-terminal-unofficial.spec
# Source: cd DIR; rpmbuild --define "_topdir ." -bs SPECS/xfce4-terminal-unofficial.spec
#         (the header of a source package keeps _topdir, so it must not be absolute)
%global app      xfce4-terminal
%global appdir   /opt/%{app}
%{!?gtkroot: %global gtkroot %{nil}}
%{!?gtkpc:   %global gtkpc   %{nil}}
%{!?jobs:    %global jobs    2}

# Nothing that identifies the build machine or a person goes into the package.
%global _buildhost            aix-build.invalid
%global packager              Unofficial build
%global vendor                Unofficial build (not affiliated with the upstream project)
%global debug_package         %{nil}
%global __os_install_post     %{nil}

Name:           xfce4-terminal-unofficial
Version:        1.1.5
Release:        1
Summary:        Terminal window (unofficial AIX port of Xfce Terminal)
License:        GPL-2.0-or-later AND GPL-2.0-only AND GPL-3.0-or-later AND LGPL-3.0-or-later AND LGPL-2.1-or-later AND LGPL-2.0-or-later AND LGPL-2.0-only AND BSD-2-Clause AND MIT AND BSD-3-Clause AND CC-BY-SA-4.0
URL:            https://www.xfce.org
Group:          User Interface/X
Vendor:         %{vendor}
Packager:       %{packager}
# Made by prepare-source.sh: upstream sources with the patches applied, rpm/ and what the build needs.
Source0:        xfce4-terminal-src.tar.gz
BuildRoot:      %{_topdir}/BUILDROOT/%{name}-%{version}-%{release}
# The generators of rpm on AIX would offer our private libraries to every package,
# so the dependencies are written by hand.
AutoReqProv:    no
%if "%{_os}" == "aix"
Requires:       gtk3-common(abi) = 1
Requires:       glib2 >= 2.87.3
Requires:       gdk-pixbuf >= 2.35.1
Requires:       gettext
Requires:       dbus
Requires:       fontconfig
Requires:       harfbuzz
Requires:       fribidi >= 1.0.13
Requires:       pcre2 >= 10.47
Requires:       libgcc >= 1:13
Requires:       libstdc++ >= 1:13
Requires:       dejavu-sans-mono-fonts
%endif

%description
Xfce Terminal is a terminal window with tabs, colors and UTF-8 text. It uses VTE.
This is an unofficial AIX port. It is modified for AIX and is not made or
supported by the Xfce or GNOME authors. Everything is installed under %{appdir}.
Start it with %{appdir}/bin/xfce4-terminal.

%prep
%setup -q -n xfce4-terminal-src

%build
GTKROOT=%{gtkroot} GTKPC=%{gtkpc} sh rpm/build-staged.sh xfce4-terminal $PWD $PWD/work $PWD/stage %{jobs}

%install
mkdir -p %{buildroot}/opt
cp -Rp stage%{appdir} %{buildroot}/opt/
D=%{buildroot}%{appdir}
# Only what the terminal needs is shipped. The libraries also install programs, menu entries and headers.
mkdir -p unused $D/libexec
mv $D/bin/xfce4-terminal $D/libexec/xfce4-terminal
for d in bin sbin include etc lib/pkgconfig share/icons/hicolor/scalable share/applications/xfce4-about.desktop libexec/vte-urlencode-cwd; do
  if [ -e $D/$d ]; then mkdir -p unused/$(dirname $d); mv $D/$d unused/$d; fi
done
for f in $D/share/*; do
  case $(basename $f) in applications|dbus-1|icons|locale|xfce4) ;; *) mkdir -p unused/share; mv $f unused/share/ ;; esac
done
mkdir -p $D/bin $D/share/licenses $D/share/doc $D/share/xfce4-terminal
cp rpm/terminal/xfce4-terminal.sh $D/bin/xfce4-terminal
cp rpm/terminal/fonts.conf $D/share/xfce4-terminal/fonts.conf
cp rpm/terminal/mimeinfo.cache $D/share/applications/mimeinfo.cache
cp rpm/terminal/README.AIX $D/share/doc/README.AIX
cp rpm/LICENSE.MIT-added compat/COPYING.daemon $D/share/licenses/
cp rpm/README.pictures $D/share/licenses/README.pictures
# Menu entries work without our folder in PATH.
for f in $D/share/applications/*.desktop $D/etc/xdg/autostart/*.desktop; do
  [ -f $f ] || continue
  sed -n -e 's/^Exec=//p' -e 's/^TryExec=//p' $f | sed 's/ .*//' | sort -u | while read n; do
    case $n in /*|"") ;; *) if [ -f $D/bin/$n ]; then sed -e "s,^Exec=$n\$,Exec=%{appdir}/bin/$n," -e "s,^Exec=$n ,Exec=%{appdir}/bin/$n ," -e "s,^TryExec=$n\$,TryExec=%{appdir}/bin/$n," $f > work/d; cp work/d $f; fi ;; esac
  done
done
# Marks this folder for the desktop: see start-xfce.
: > $D/share/applications/.unofficial-rpm
for d in src/*; do
  n=$(basename $d)
  for f in $d/COPYING* $d/LICENSE $d/License; do [ ! -f $f ] || cp $f $D/share/licenses/$(basename $f).$n; done
done
for f in work/nettle/nettle-*/COPYING*; do cp $f $D/share/licenses/$(basename $f).nettle; done
sed '/[*][/]/q' src/lz4/lz4.c > $D/share/licenses/LICENSE.lz4
cp patches/*.patch $D/share/doc/
# meson makes links to .so files that AIX does not have.
find $D/lib -name 'lib*.so*' -type l | while read l; do [ -e $l ] || rm -f $l; done
find $D -type d -exec chmod 755 {} \;
find $D -type f -exec chmod 644 {} \;
find $D/bin $D/sbin $D/libexec $D/lib -type f 2>/dev/null | while read f; do chmod 755 $f; done
# Debug data of libgcc names folders of the machine that built gcc. strip does not work inside
# archives, so each member is taken out, stripped and put into a new archive.
%if "%{_os}" == "aix"
find $D/bin $D/sbin $D/libexec $D/lib -type f 2>/dev/null | grep -v '[.]a$' | while read f; do
  if /usr/bin/dump -X64 -H $f 2>/dev/null | grep Loader >/dev/null; then /usr/bin/strip -X64 $f; fi
done
mkdir work/strip
for a in $(find $D/lib -name '*.a' -type f); do
  ( cd work/strip; m=$(/usr/bin/ar -X64 -t $a); /usr/bin/ar -X64 -x $a
    chmod u+w $m; /usr/bin/strip -X64 $m; /usr/bin/ar -X64 -c -q new.a $m; cat new.a > $a; rm -f $m new.a )
done
%endif

%files
%defattr(-,root,system,-)
%{appdir}

%changelog
* Sun Dec 27 2026 Unofficial build - 1.1.5-1
- First package
