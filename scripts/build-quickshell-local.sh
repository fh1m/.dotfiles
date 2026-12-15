#!/usr/bin/env bash
# Rebuild the archived Noctalia Quickshell fork against this machine's Qt.
# The packaged binary remains available; sensei-shell checks the Qt stamp.
set -euo pipefail

revision=606adedbfea92caba306730edd0f6adba4acf310
source_dir="${XDG_CACHE_HOME:-$HOME/.cache}/sensei-noctalia-qs/source"
build_dir="${XDG_CACHE_HOME:-$HOME/.cache}/sensei-noctalia-qs/build"
prefix="$HOME/.local/opt/sensei-quickshell"
stage="$prefix.staging"
qtpaths=/usr/lib/qt6/bin/qtpaths
qt_version="$("$qtpaths" --query QT_VERSION)"
test -n "$qt_version"
if [ -e "$stage" ]; then
    printf 'Staging directory exists: %s. Inspect it before retrying.\n' "$stage" >&2
    exit 1
fi

if [ ! -d "$source_dir/.git" ]; then
    mkdir -p "$(dirname "$source_dir")"
    git init -q "$source_dir"
    git -C "$source_dir" remote add origin https://github.com/noctalia-dev/noctalia-qs.git
    git -C "$source_dir" fetch --depth 1 origin "$revision"
    git -C "$source_dir" checkout --detach -q FETCH_HEAD
fi
if [ "$(git -C "$source_dir" rev-parse HEAD)" != "$revision" ]; then
    printf 'Unexpected upstream revision; review before rebuilding.\n' >&2
    exit 1
fi

# Port of upstream 5d5d49873fe8cf1f99ddfd5006ceb2057c5c9b13:
# Qt 6.12 requires complete MOC types; retain our pinned fork.
compat_patch="$(dirname "$(realpath "$0")")/patches/quickshell-qt612.patch"
if ! git -C "$source_dir" apply --reverse --check "$compat_patch" 2>/dev/null; then
    git -C "$source_dir" apply --check "$compat_patch"
    git -C "$source_dir" apply "$compat_patch"
fi

cmake -S "$source_dir" -B "$build_dir" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="$stage" \
    -DCRASH_HANDLER=OFF -DUSE_JEMALLOC=ON \
    -DDISTRIBUTOR='Sensei local Qt rebuild'
nice -n 10 ionice -c 3 cmake --build "$build_dir" -j 2
cmake --install "$build_dir"
test -x "$stage/bin/qs"
# Upstream installs qs as an absolute symlink into the staging prefix. Make it
# relative before moving the tree, otherwise the installed command breaks.
ln -sfn quickshell "$stage/bin/qs"
if [ "$("$qtpaths" --query QT_VERSION)" != "$qt_version" ]; then
    printf 'System Qt changed during the build; leaving the current runtime in place.\n' >&2
    exit 1
fi
version_info="$(env -u LD_LIBRARY_PATH -u LD_PRELOAD LC_ALL=C timeout 10 "$stage/bin/qs" --version -v 2>&1)"
if ! grep -Fq "Qt: $qt_version (built against $qt_version)" <<< "$version_info"; then
    printf 'Staged Quickshell does not report matching build and runtime Qt %s.\n%s\n' "$qt_version" "$version_info" >&2
    exit 1
fi
printf '%s\n' "$qt_version" > "$stage/qt-version"

if [ -e "$prefix" ]; then
    mv "$prefix" "$prefix.previous.$(date +%Y%m%d-%H%M%S)"
fi
mv "$stage" "$prefix"
printf 'Built %s against Qt %s; restart sensei-shell to use it.\n' \
    "$revision" "$(cat "$prefix/qt-version")"
