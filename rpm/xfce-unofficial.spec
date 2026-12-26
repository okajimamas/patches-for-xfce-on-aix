# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Unofficial AIX package of the Xfce desktop. Same layout as btop-unofficial and pcmanfm-unofficial.
# Binary: rpmbuild --define "_topdir ABSOLUTE_DIR" [--define "gtkroot DIR" --define "gtkpc DIR"] -bb xfce-unofficial.spec
# Source: cd DIR; rpmbuild --define "_topdir ." -bs SPECS/xfce-unofficial.spec
#         (the header of a source package keeps _topdir, so it must not be absolute)
%global app      xfce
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

Name:           xfce-unofficial
Version:        4.20
Release:        1
Summary:        Xfce desktop (unofficial AIX port)
License:        GPL-2.0-or-later AND GPL-2.0-only AND LGPL-2.0-or-later AND LGPL-2.0-only AND LGPL-2.1-or-later AND MIT AND HPND-sell-variant AND CC-BY-SA-4.0 AND BSD-3-Clause
URL:            https://www.xfce.org
Group:          User Interface/Desktops
Vendor:         %{vendor}
Packager:       %{packager}
# Made by prepare-source.sh: upstream sources with the patch applied, rpm/ and what the build needs.
Source0:        xfce-src.tar.gz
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
Requires:       freetype2
Requires:       harfbuzz
%endif

%description
The Xfce 4.20 desktop: session, window manager, panel, desktop, settings and
application finder. This is an unofficial AIX port. It is modified for AIX and is
not made or supported by the Xfce authors. Everything is installed under
%{appdir}. Start it with %{appdir}/bin/start-xfce.

%prep
%setup -q -n xfce-src

%build
GTKROOT=%{gtkroot} GTKPC=%{gtkpc} sh rpm/build-staged.sh xfce $PWD $PWD/work $PWD/stage %{jobs}

%install
mkdir -p %{buildroot}/opt
cp -Rp stage%{appdir} %{buildroot}/opt/
D=%{buildroot}%{appdir}
# Only for building other programs or of no use here: not shipped.
for d in include lib/pkgconfig share/pkgconfig share/gtk-doc share/vala share/gir-1.0 share/metainfo share/aclocal; do
  if [ -d $D/$d ]; then mkdir -p unused/$d; mv $D/$d unused/$d/; fi
done
mkdir -p $D/share/licenses $D/share/doc
cp -R overlay/. $D/share/
cp rpm/helpers/* $D/bin/
cp rpm/start-xfce.sh $D/bin/start-xfce
mkdir -p $D/etc/xdg/xfce4/xfconf/xfce-perchannel-xml
cp rpm/helpers.rc $D/etc/xdg/xfce4/helpers.rc
cp rpm/desktop-browser.desktop $D/share/xfce4/helpers/
cp etc/xfce-perchannel-xml/*.xml $D/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/
# The icons of gtk3-common are Tango; there is no cursor theme.
sed -e '/CursorThemeName/d' -e '/IconThemeName/s/Adwaita/Tango/' -e 's,<property name="FontName",<property name="MenuImages" type="bool" value="true"/>&,' etc/xfce-perchannel-xml/xsettings.xml > $D/etc/xdg/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml
# gdk-pixbuf of the AIX Toolbox cannot read SVG: the PNG files of overlay/ replace these.
mkdir -p unused/svg
[ ! -d $D/share/icons/hicolor/scalable ] || mv $D/share/icons/hicolor/scalable unused/svg/
for f in $D/share/backgrounds/xfce/*.svg; do [ ! -f $f ] || mv $f unused/svg/; done
cp rpm/README.AIX $D/share/doc/README.AIX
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
cp OVERLAY.md $D/share/licenses/README.pictures
cp rpm/LICENSE.MIT-added compat/COPYING.daemon $D/share/licenses/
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
* Sat Dec 26 2026 Unofficial build - 4.20-1
- First package
