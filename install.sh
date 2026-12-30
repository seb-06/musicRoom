#!/bin/sh
# Puts the plugin, the command, the icon and a launcher entry into place.
# A git checkout is linked, so changes show up at once. A download is copied.
# With DMS it becomes a plugin, without it starts by itself at login.
# install.sh [alone|uninstall]
set -eu
here=$(cd -- "$(dirname -- "$0")" && pwd -P)
config="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
bin="$HOME/.local/bin"
home="$data/musicroom"
plugin="$config/dms/plugins/musicRoom"
icon="$data/icons/hicolor/scalable/apps/musicroom.svg"
entry="$data/applications/musicroom.desktop"
start="$config/autostart/musicroom.desktop"

ours() {
    grep -qs '"id": "musicRoom"' "$1/plugin.json"
}

if [ "${1:-}" = uninstall ]; then
    for link in "$plugin" "$bin/musicroom" "$icon"; do
        if [ -L "$link" ]; then rm -- "$link"; fi
    done
    rm -f -- "$entry" "$start"
    if [ ! -e "$home/.git" ] && ours "$home"; then rm -r -- "$home"; fi
    echo "Removed. Your settings are still in $config/musicroom, remembered covers in ${XDG_CACHE_HOME:-$HOME/.cache}/musicroom."
    if command -v dms >/dev/null; then echo "Restart DMS: systemctl --user restart dms.service"; fi
    exit
fi

with=dms
if [ "${1:-}" = alone ] || ! command -v dms >/dev/null; then with=alone; fi

missing() {
    echo "$1 is missing" >&2
    exit 1
}
command -v lua >/dev/null || missing "lua"
command -v qs >/dev/null || command -v quickshell >/dev/null || [ "$with" = dms ] || missing "Quickshell (https://quickshell.org)"

link() {
    mkdir -p -- "$(dirname -- "$2")"
    if [ -e "$2" ] && [ ! -L "$2" ]; then
        echo "$2 already exists and is not a link, left alone" >&2
        return
    fi
    ln -sfn -- "$1" "$2"
    echo "$2"
}

if [ ! -e "$here/.git" ] && [ "$here" != "$home" ]; then
    if [ -e "$home" ] && { [ -e "$home/.git" ] || ! ours "$home"; }; then
        echo "$home already exists and is not a copy of Music Room" >&2
        exit 1
    fi
    mkdir -p -- "$data"
    rm -rf -- "$home.new"
    cp -R -- "$here" "$home.new"
    rm -rf -- "$home"
    mv -- "$home.new" "$home"
    here=$home
    echo "$home"
fi

if [ "$with" = dms ]; then
    link "$here" "$plugin"
    rm -f -- "$start"
elif [ -L "$plugin" ]; then
    rm -- "$plugin"
fi
link "$here/bin/musicroom" "$bin/musicroom"
link "$here/assets/icon.svg" "$icon"

mkdir -p -- "$(dirname -- "$entry")"
cat > "$entry" <<END
[Desktop Entry]
Type=Application
Name=Music Room
Comment=Settings for the listening room on your wallpaper
Exec=$bin/musicroom
Icon=musicroom
Categories=Settings;DesktopSettings;
Keywords=wallpaper;vinyl;turntable;lyrics;music;
StartupWMClass=musicroom
Actions=toggle;

[Desktop Action toggle]
Name=Turn the room off or on until the next login
Exec=$bin/musicroom toggle
END
echo "$entry"
if [ "$with" = dms ]; then
    echo "Restart DMS, then: dms ipc call plugins enable musicRoom"
    exit
fi

mkdir -p -- "$(dirname -- "$start")"
cat > "$start" <<END
[Desktop Entry]
Type=Application
Name=Music Room
Exec=$bin/musicroom start
Icon=musicroom
NoDisplay=true
END
echo "$start"
echo "Start it now with: $bin/musicroom start"
echo "Hyprland, Sway and niri may not start it at login by themselves, then add that command to their config."
