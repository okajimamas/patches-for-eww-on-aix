# Copyright 2026 okajimamas. SPDX-License-Identifier: MIT
# Unofficial AIX package of eww. Same layout as btop-unofficial and pcmanfm-unofficial.
# Binary: rpmbuild --define "_topdir ABSOLUTE_DIR" [--define "gtkroot DIR" --define "gtkpc DIR"] -bb eww-unofficial.spec
# Source: cd DIR; rpmbuild --define "_topdir ." -bs SPECS/eww-unofficial.spec
#         (the header of a source package keeps _topdir, so it must not be absolute)
%global app      eww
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

Name:           eww-unofficial
Version:        0.6.0
Release:        1
Summary:        Desktop widgets (unofficial AIX port of eww)
# The Rust crates in the program are under MIT, Apache-2.0 and similar licenses: see RUST-CRATES.
License:        MIT AND Apache-2.0 AND LGPL-3.0-only AND CC0-1.0 AND Unicode-DFS-2016 AND (Apache-2.0 WITH LLVM-exception)
URL:            https://github.com/elkowar/eww
Group:          User Interface/Desktops
Vendor:         %{vendor}
Packager:       %{packager}
# Made by prepare-source.sh: eww with the AIX changes, libdbusmenu, all Rust crates, rpm/.
Source0:        eww-src.tar.gz
BuildRoot:      %{_topdir}/BUILDROOT/%{name}-%{version}-%{release}
# The dependencies are written by hand, as in the other packages that use gtk3-common.
AutoReqProv:    no
%if "%{_os}" == "aix"
Requires:       gtk3-common(abi) = 1
Requires:       glib2 >= 2.87.3
Requires:       gdk-pixbuf >= 2.35.1
# From the AIX fileset libunwind.rte; the package AIX-rpm provides the names of the libraries of AIX.
Requires:       libunwind.a(libunwind.so.1)
%endif

%description
eww shows widgets on the desktop that are described in a simple language.
This is an unofficial AIX port of eww 0.6.0 (X11 only). It is modified for AIX
and is not made or supported by the eww authors. Everything is installed under
%{appdir}. An example shows CPU, memory, disk and network use:
%{appdir}/bin/eww -c %{appdir}/share/examples/monitor open monitor

%prep
%setup -q -n eww-src

%build
GTKROOT=%{gtkroot} GTKPC=%{gtkpc} sh rpm/build-staged.sh $PWD $PWD/work %{jobs}

%install
D=%{buildroot}%{appdir}
mkdir -p $D/bin $D/libexec $D/share/licenses/crates $D/share/doc $D/share/examples/monitor $D/share/examples/monitor-full
cp work/target/release/eww $D/libexec/eww.bin
%if "%{_os}" == "aix"
/usr/bin/strip -X64 $D/libexec/eww.bin
%else
strip $D/libexec/eww.bin
%endif
cp rpm/eww.sh $D/bin/eww
cp example/* $D/share/examples/monitor/
cp example-full/* $D/share/examples/monitor-full/
cp eww/LICENSE $D/share/licenses/LICENSE.eww
cp eww/vendor-aix/zbus/LICENSE $D/share/licenses/LICENSE.zbus
for f in COPYING COPYING.2.1 COPYING-GPL3; do cp dbusmenu/$f $D/share/licenses/$f.libdbusmenu; done
cp rpm/LICENSE.MIT-added $D/share/licenses/
cp licenses/RUST-CRATES $D/share/licenses/
cp -R licenses/crates/. $D/share/licenses/crates/
cp rpm/README.AIX $D/share/doc/README.AIX
cp README.md $D/share/doc/README.port
find $D -type d -exec chmod 755 {} \;
find $D -type f -exec chmod 644 {} \;
chmod 755 $D/bin/eww $D/libexec/eww.bin

%files
%defattr(-,root,system,-)
%{appdir}

%changelog
* Sat Dec 26 2026 Unofficial build - 0.6.0-1
- First package
