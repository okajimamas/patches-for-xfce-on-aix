# Copyright 2026 okajimamas. SPDX-License-Identifier: GPL-2.0-or-later
# Unofficial AIX package of Mousepad. Same layout as btop-unofficial and pcmanfm-unofficial.
# Binary: rpmbuild --define "_topdir ABSOLUTE_DIR" [--define "gtkroot DIR" --define "gtkpc DIR"] -bb mousepad-unofficial.spec
# Source: cd DIR; rpmbuild --define "_topdir ." -bs SPECS/mousepad-unofficial.spec
#         (the header of a source package keeps _topdir, so it must not be absolute)
%global app      mousepad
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

Name:           mousepad-unofficial
Version:        0.7.1
Release:        1
Summary:        Text editor (unofficial AIX port of Mousepad)
License:        GPL-2.0-or-later AND LGPL-2.1-or-later AND LGPL-2.0-or-later AND MIT AND CC-BY-SA-4.0 AND BSD-3-Clause
URL:            https://www.xfce.org
Group:          Applications/Editors
Vendor:         %{vendor}
Packager:       %{packager}
# Made by prepare-source.sh: upstream sources with the patch applied, rpm/ and what the build needs.
Source0:        mousepad-src.tar.gz
BuildRoot:      %{_topdir}/BUILDROOT/%{name}-%{version}-%{release}
# The generators of rpm on AIX would offer our private libraries to every package,
# so the dependencies are written by hand.
AutoReqProv:    no
%if "%{_os}" == "aix"
Requires:       gtk3-common(abi) = 1
Requires:       glib2 >= 2.87.3
Requires:       gdk-pixbuf >= 2.35.1
Requires:       gettext
Requires:       libxml2
Requires:       harfbuzz
Requires:       fribidi
%endif

%description
Mousepad is a simple text editor with tabs and syntax colors.
This is an unofficial AIX port. It is modified for AIX and is not made or
supported by the Xfce authors. Everything is installed under %{appdir}.
Start it with %{appdir}/bin/mousepad.

%prep
%setup -q -n mousepad-src

%build
GTKROOT=%{gtkroot} GTKPC=%{gtkpc} sh rpm/build-staged.sh mousepad $PWD $PWD/work $PWD/stage %{jobs}

%install
mkdir -p %{buildroot}/opt
cp -Rp stage%{appdir} %{buildroot}/opt/
D=%{buildroot}%{appdir}
# Only for building other programs or of no use here: not shipped.
for d in include lib/pkgconfig share/pkgconfig share/gtk-doc share/vala share/gir-1.0 share/metainfo share/aclocal; do
  if [ -d $D/$d ]; then mkdir -p unused/$d; mv $D/$d unused/$d/; fi
done
mkdir -p $D/share/licenses $D/share/doc
mkdir -p $D/libexec
mv $D/bin/mousepad $D/libexec/mousepad.bin
cp rpm/mousepad.sh $D/bin/mousepad
cp rpm/mousepad-mimeinfo.cache $D/share/applications/mimeinfo.cache
glib-compile-schemas $D/share/glib-2.0/schemas
cp rpm/README.mousepad $D/share/doc/README.AIX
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
cp rpm/README.pictures $D/share/licenses/README.pictures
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
* Sat Dec 26 2026 Unofficial build - 0.7.1-1
- First package
