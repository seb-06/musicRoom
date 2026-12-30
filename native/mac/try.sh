#!/bin/bash
# try.sh PROGRAM FOLDER : runs the room with a pretend player and takes pictures
set -u
program=$(cd "$(dirname "$1")" && pwd)/$(basename "$1") here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$2"; seen=$(cd "$2" && pwd)
export MC=$seen/player HOME=$seen/home; mkdir -p "$MC" "$HOME/.config/musicroom" "$seen/bin"
cp "$here/pretend-media-control" "$seen/bin/media-control"; chmod +x "$seen/bin/media-control"
export PATH=$seen/bin:$PATH
echo 'return { behaviour = { linger = 600, videos = true }, room = { place = "Berlin" } }' > "$HOME/.config/musicroom/settings.lua"
bad=0
status() { "$program" status 2>&1; }
want() { if status | grep -q "$2"; then echo "ok   $1"; else echo "BAD  $1: $(status | cut -c1-300)"; bad=1; fi; }
picture() { screencapture -x "$seen/$1.png" || echo "no picture of $1"; }

"$program" run > "$seen/room.log" 2>&1 & room=$!
sleep 5
want "waits without music" '"showing":false'
picture 0-before
media-control set '{"fresh":1,"bundleIdentifier":"com.apple.Music","title":"Clocks","artist":"Coldplay","album":"A Rush of Blood to the Head","durationMicros":307000000,"playing":true,"playbackRate":1,"elapsedTimeMicros":61000000,"art":"'"$here"'/../../assets/crate.png"}'
sleep 12
want "comes with music" '"showing":true'
want "knows the player" '"player":"Music"'
want "has the lyrics" '"lyrics":"ready"'
want "has the cover" '"covers":1'
want "has the weather" 'Berlin'
picture 1-music
swift "$here/look.swift" "$room" | tee "$seen/windows.txt"
read -r x y < <(awk '/^record/ { print $2, $3 }' "$seen/windows.txt")
swift "$here/click.swift" "${x:-0}" "${y:-0}"; sleep 2
grep -q '^pause\|^toggle' "$MC/calls" && echo "ok   a click on the record pauses" || echo "note a click did nothing, macOS may not allow pretend clicks here"
"$program" play; sleep 2
"$program" run; [ $? = 1 ] && kill -0 "$room" && echo "ok   refuses a second one" || { echo "BAD  second one"; bad=1; }
"$program" autostart on; plutil -lint "$HOME/Library/LaunchAgents/"*.plist || bad=1; "$program" autostart off
"$program" --tool lua "$(dirname "$program")/../Resources/share/config/settings.lua" set "$HOME/.config/musicroom/settings.lua" text.depth=0.25 | cut -c1-80
grep -q 'depth = 0.25' "$HOME/.config/musicroom/settings.lua" && echo "ok   saves settings" || { echo "BAD  saves settings"; bad=1; }
ps -o %cpu,rss -p "$room"
"$program" text > "$seen/app.log" 2>&1 & app=$!
sleep 9; picture 2-settings
kill "$app"
media-control set '{"fresh":1,"bundleIdentifier":"com.apple.WebKit.GPU","parentApplicationBundleIdentifier":"com.apple.Safari","title":"A long film","durationMicros":900000000,"playing":true,"playbackRate":1}'
sleep 8
want "television for videos" '"kind":"video"'
picture 3-video
kill -0 "$room" 2>/dev/null || { echo "BAD  the room ended too early"; bad=1; }
"$program" stop; sleep 2
if kill -0 "$room" 2>/dev/null; then echo "BAD  still runs"; bad=1; kill "$room"; else echo "ok   stops"; fi
echo "--- room"; cat "$seen/room.log"; echo "--- settings"; cat "$seen/app.log"
rm -rf "$seen/home" "$seen/bin"
exit $bad
