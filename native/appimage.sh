#!/bin/bash
# Builds dist/MusicRoom-x86_64.AppImage, needs only podman or docker
#   native/appimage.sh          the whole thing
#   native/appimage.sh inside   the part that runs in the container
set -euo pipefail
root=$(cd -- "$(dirname -- "$0")/.." && pwd -P)

if [ "${1:-}" != inside ]; then
    engine=$(command -v podman || command -v docker)
    cache=${MUSICROOM_BUILD:-${XDG_CACHE_HOME:-$HOME/.cache}/musicroom-build}
    mkdir -p "$cache" "$root/dist"
    "$engine" build -q -t musicroom-build -f "$root/native/Containerfile" "$root/native"
    exec "$engine" run --rm --security-opt label=disable -v "$root:/src:ro" -v "$cache:/build" -v "$root/dist:/dist" musicroom-build /src/native/appimage.sh inside
fi

cmake -G Ninja -S /src/native -B /build -DCMAKE_BUILD_TYPE=Release > /build/cmake.log || { cat /build/cmake.log; exit 1; }
cmake --build /build --target all > /build/ninja.log || { cat /build/ninja.log; exit 1; }

version=$(sed -n 's/.*"version": "\(.*\)".*/\1/p' /src/plugin.json)
qt=/opt/qt/now kde=/opt/kde/lib/x86_64-linux-gnu dir=/build/AppDir
rm -rf "$dir"
mkdir -p "$dir"/usr/{lib,plugins,qml/QtQuick}
cp -r /build/stage/bin /build/stage/share "$dir/usr"

for part in platforms/libqwayland wayland-shell-integration/libxdg-shell wayland-graphics-integration-client/libqt-plugin-wayland-egl \
    wayland-graphics-integration-client/libdmabuf-server wayland-decoration-client/libbradient wayland-decoration-client/libadwaita \
    imageformats/libqjpeg imageformats/libqwebp imageformats/libqgif imageformats/libqwbmp imageformats/libqsvg iconengines/libqsvgicon \
    tls/libqopensslbackend platforminputcontexts/libcomposeplatforminputcontextplugin platforminputcontexts/libibusplatforminputcontextplugin \
    platformthemes/libqxdgdesktopportal; do
    install -D "$qt/plugins/$part.so" "$dir/usr/plugins/$part.so"
done
install -D -t "$dir/usr/plugins/wayland-shell-integration" "$kde/plugins/wayland-shell-integration/liblayer-shell.so"
cp -r "$qt/qml/QtQml" "$qt/qml/QML" "$dir/usr/qml"
for part in Effects Layouts Shapes Window; do cp -r "$qt/qml/QtQuick/$part" "$dir/usr/qml/QtQuick"; done
cp "$qt"/qml/QtQuick/{qmldir,plugins.qmltypes,libqtquick2plugin.so} "$dir/usr/qml/QtQuick"
rm -rf "$dir/usr/qml/QtQml/XmlListModel"
find "$dir/usr/qml" \( -name '*.qmltypes' -o -name '*.debug' -o -name 'objects-*' \) -prune -exec rm -r {} +

# everything these need, except what belongs to the system (graphics, fonts, C library)
system='^(ld-linux.*|lib(c|m|dl|rt|pthread|resolv|util|stdc\+\+|gcc_s|GL|EGL|GLX|GLdispatch|OpenGL|gbm|drm|fontconfig|freetype|expat|z|glib-2\.0|gthread-2\.0|pcre|wayland-[a-z]+|X11|xcb|Xau|Xdmcp|dbus-1|systemd|bsd|md|gpg-error|gcrypt|cap|lzma|zstd|lz4|ssl|crypto)\.so.*)$'
mkdir "$dir/usr/lib/spare"
cp -L /usr/lib/x86_64-linux-gnu/lib{ssl,crypto}.so.3 "$dir/usr/lib/spare"
more=yes
while [ -n "$more" ]; do
    more=
    for name in $(find "$dir/usr" -type f \( -name '*.so*' -o -path '*/bin/musicroom' \) -exec patchelf --print-needed {} \; | sort -u); do
        if [ -e "$dir/usr/lib/$name" ] || grep -qE "$system" <<< "$name"; then continue; fi
        cp -L "$(ls "$qt/lib/$name" "$kde/$name" "/usr/lib/x86_64-linux-gnu/$name" 2> /dev/null | head -1)" "$dir/usr/lib/$name"
        more=yes
    done
done
patchelf --set-rpath '$ORIGIN/../lib' "$dir/usr/bin/musicroom"
find "$dir/usr/lib" -type f -exec patchelf --set-rpath '$ORIGIN' {} \;
find "$dir/usr/plugins" "$dir/usr/qml" -name '*.so' | while read -r file; do
    patchelf --set-rpath "\$ORIGIN/$(realpath --relative-to="$(dirname "$file")" "$dir/usr/lib")" "$file"
done
find "$dir/usr" -type f \( -name '*.so*' -o -path '*/bin/musicroom' \) -exec strip --strip-unneeded {} \;
printf '[Paths]\nPrefix = ..\nPlugins = plugins\nQmlImports = qml\n' > "$dir/usr/bin/qt.conf"

install -D -m 644 /src/native/musicroom.desktop "$dir/usr/share/applications/musicroom.desktop"
install -D -m 644 /src/assets/icon.svg "$dir/usr/share/icons/hicolor/scalable/apps/musicroom.svg"
cp "$dir/usr/share/applications/musicroom.desktop" "$dir/usr/share/icons/hicolor/scalable/apps/musicroom.svg" "$dir"
ln -s musicroom.svg "$dir/.DirIcon"
ln -s usr/bin/musicroom "$dir/AppRun"

out=/dist/MusicRoom-x86_64.AppImage
rm -f "$out"
ARCH=x86_64 VERSION=$version /opt/appimage/squashfs-root/AppRun --runtime-file /opt/appimage/runtime "$dir" "$out" > /build/appimage.log 2>&1 || { cat /build/appimage.log; exit 1; }
du -h "$out"
