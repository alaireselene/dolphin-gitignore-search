#!/usr/bin/env bash
set -euo pipefail

repo=$(cd -- "$(dirname -- "$0")" && pwd)
build="$repo/build"
version=26.08.3
arch=$(rpm --eval '%{_arch}')
[[ "$(rpm -q --qf '%{VERSION}' kio-extras)" == "$version" ]] || {
    printf 'The patch targets KIO Extras %s. See README.md.\n' "$version" >&2
    exit 1
}

mkdir -p "$build"/{rpms,sysroot,src,plugin/kf6/kio}
for runtime in qt6-qtbase kf6-kio-core-libs kf6-kcoreaddons kf6-kconfig kf6-ki18n; do
    devel="${runtime%-core-libs}-devel"
    release=$(rpm -q --qf '%{VERSION}-%{RELEASE}' "$runtime")
    package="$devel-$release.$arch"
    if [[ ! -f "$build/rpms/$package.rpm" ]]; then
        dnf --repo=fedora --repo=updates -q download --destdir "$build/rpms" "$package"
    fi
    rpm -K "$build/rpms/$package.rpm"
    (cd "$build/sysroot" && rpm2cpio "$build/rpms/$package.rpm" | cpio -idmu --quiet)
done

source_dir="$build/src"
upstream="https://raw.githubusercontent.com/KDE/kio-extras/v$version"
for file in filenamesearch.json kio_filenamesearch.cpp kio_filenamesearch.h kio_filenamesearch_p.h; do
    curl -fLsS --retry 2 "$upstream/filenamesearch/$file" -o "$source_dir/$file"
done
curl -fLsS --retry 2 "$upstream/common/udsentry_compat.h" -o "$source_dir/udsentry_compat.h"
(cd "$source_dir" && sha256sum -c "$repo/upstream.sha256")
patch --directory "$source_dir" -p1 < "$repo/project-search.patch"
cat > "$source_dir/kio_filenamesearch_debug.h" <<'HEADER'
#pragma once
#include <QLoggingCategory>
Q_DECLARE_LOGGING_CATEGORY(KIO_FILENAMESEARCH)
HEADER

sysroot="$build/sysroot/usr"
qt="$sysroot/include/qt6"
kf="$sysroot/include/KF6"
libdir=$(rpm --eval '%{_libdir}')
qttools="$build/sysroot$libdir/qt6"
flags=(-I"$source_dir" -I"$qt" -I"$qt/QtCore" -I"$qt/QtDBus" -I"$qt/QtNetwork" -I"$qt/QtGui"
       -I"$qttools/mkspecs/linux-g++" -I"$kf/KIO" -I"$kf/KIOCore"
       -I"$kf/KCoreAddons" -I"$kf/KConfigCore" -I"$kf/KI18n")

cd "$source_dir"
"$qttools/libexec/moc" "${flags[@]}" kio_filenamesearch.cpp -o kio_filenamesearch.moc
"$qttools/libexec/moc" "${flags[@]}" kio_filenamesearch.h -o moc_kio_filenamesearch.cpp
g++ -std=c++20 -O2 -fPIC -shared -Wl,-z,defs '-DTRANSLATION_DOMAIN="kio6_filenamesearch"' "${flags[@]}" \
    kio_filenamesearch.cpp -o "$build/plugin/kf6/kio/kio_filenamesearch.so" \
    -l:libKF6KIOCore.so.6 -l:libKF6CoreAddons.so.6 -l:libKF6I18n.so.6 \
    -l:libQt6Core.so.6 -l:libQt6DBus.so.6 -l:libQt6Network.so.6
