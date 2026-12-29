#!/bin/sh
# Links the plugin, the command and the icon into place and adds a launcher entry.
set -eu
here=$(cd -- "$(dirname -- "$0")" && pwd)
config="${XDG_CONFIG_HOME:-$HOME/.config}"
data="${XDG_DATA_HOME:-$HOME/.local/share}"
bin="$HOME/.local/bin"

for need in dms lua; do
    command -v "$need" >/dev/null || { echo "$need is missing" >&2; exit 1; }
done

link() {
    mkdir -p -- "$(dirname -- "$2")"
    if [ -e "$2" ] && [ ! -L "$2" ]; then
        echo "$2 already exists and is not a link, left alone" >&2
        return
    fi
    ln -sfn -- "$1" "$2"
    echo "$2"
}

link "$here" "$config/dms/plugins/musicRoom"
link "$here/bin/musicroom" "$bin/musicroom"
link "$here/assets/icon.svg" "$data/icons/hicolor/scalable/apps/musicroom.svg"

entry="$data/applications/musicroom.desktop"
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
Exec=dms ipc call musicRoom toggle
END
echo "$entry"
echo "Restart DMS, then: dms ipc call plugins enable musicRoom"
