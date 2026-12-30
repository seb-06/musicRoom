#!/bin/bash
# try.sh PROGRAM FOLDER : runs the room with a pretend player and takes pictures
set -u
program=$(cd "$(dirname "$1")" && pwd)/$(basename "$1") here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$2"; seen=$(cd "$2" && pwd)
export MC=$seen/player HOME=$seen/home; mkdir -p "$MC" "$HOME/.config/musicroom" "$seen/bin"
cp "$here/pretend-media-control" "$seen/bin/media-control"; chmod +x "$seen/bin/media-control"
export PATH=$seen/bin:$PATH
swiftc -O -o "$seen/bin/stand" "$here/stand.swift" || exit 1
echo 'return { behaviour = { linger = 600, videos = true }, room = { place = "Berlin" } }' > "$HOME/.config/musicroom/settings.lua"
bad=0
status() { "$program" status 2>&1; }
want() { if status | grep -q "$2"; then echo "ok   $1"; else echo "BAD  $1: $(status | cut -c1-300)"; bad=1; fi; }
busy() { ps -o time= -p "$room" | awk -F'[:.]' '{ print ($1 * 60 + $2) * 100 + $3 }'; }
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
"$program" --tool lua "$here/../../config/settings.lua" set "$HOME/.config/musicroom/settings.lua" text.depth=0.25 | cut -c1-80
grep -q 'depth = 0.25' "$HOME/.config/musicroom/settings.lua" && echo "ok   saves settings" || { echo "BAD  saves settings"; bad=1; }
ps -o %cpu,rss -p "$room"
for style in painted comic twotone; do
    "$program" --tool lua "$here/../../config/settings.lua" set "$HOME/.config/musicroom/settings.lua" covers.drawn=true covers.style=$style > /dev/null
    sleep 4; picture "drawn-$style"
done
"$program" text > "$seen/app.log" 2>&1 & app=$!
sleep 9; picture 2-settings
kill "$app"
media-control set '{"fresh":1,"bundleIdentifier":"com.apple.WebKit.GPU","parentApplicationBundleIdentifier":"com.apple.Safari","title":"A long film","durationMicros":900000000,"playing":true,"playbackRate":1}'
sleep 8
want "television for videos" '"kind":"video"'
picture 3-video
kill -0 "$room" 2>/dev/null || { echo "BAD  the room ended too early"; bad=1; }
"$seen/bin/stand" cover 0.35 & cover=$!
sleep 5
want "goes on beside a small window" '"moving":true'
before=$(busy); sleep 5; visible=$(($(busy) - before))
kill "$cover"
"$seen/bin/stand" cover 0.85 & cover=$!
sleep 5
want "rests behind a large window" '"moving":false'
picture 4-behind
before=$(busy); sleep 5; behind=$(($(busy) - before))
kill "$cover"; sleep 4
want "goes on afterwards" '"moving":true'
echo "processor time in 5 s: visible $visible, behind a window $behind (hundredths of a second)"
[ $((behind * 3)) -lt "$visible" ] && echo "ok   needs little there" || { echo "BAD  works behind a window"; bad=1; }
"$program" stop; sleep 2
if kill -0 "$room" 2>/dev/null; then echo "BAD  still runs"; bad=1; kill "$room"; else echo "ok   stops"; fi

echo "--- frames"
sing='{"fresh":1,"bundleIdentifier":"com.apple.Music","title":"Clocks","artist":"Coldplay","album":"A Rush of Blood to the Head","durationMicros":307000000,"playing":true,"playbackRate":1,"elapsedTimeMicros":61000000}'
frames() { # BATTERY : drawn in 8 s, with the same part of the same song
    media-control set "$sing"
    QT_LOGGING_RULES="qt.scenegraph.time.renderloop=true" MUSICROOM_BATTERY=$1 "$program" run > "$seen/frames-$1.log" 2>&1 & room=$!
    sleep 12
    local before now; before=$(grep -c "frame rendered" "$seen/frames-$1.log"); start=$(busy)
    sleep 8
    now=$(grep -c "frame rendered" "$seen/frames-$1.log"); drawn=$((now - before)); used=$(($(busy) - start))
    "$program" stop; sleep 2
    "$program" --tool lua "$here/../../config/settings.lua" set "$HOME/.config/musicroom/settings.lua" behaviour.enabled=true > /dev/null
}
frames 0; mains=$drawn; echo "on mains: $drawn frames in 8 s, processor time $used"
frames 1; echo "on battery: $drawn frames in 8 s, processor time $used"
# 12 a second and a few more while the lyrics glide, a virtual Mac hardly manages 20 on mains
[ "$drawn" -gt 40 ] && [ "$drawn" -lt 125 ] && [ "$drawn" -lt "$mains" ] && echo "ok   draws less on battery" || { echo "BAD  draws as much on battery"; bad=1; }

echo "--- with the real media-control"
rm "$seen/bin/media-control"; hash -r
stand="$seen/Stand.app/Contents"; mkdir -p "$stand/MacOS"; cp "$seen/bin/stand" "$stand/MacOS/stand"
printf '<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>CFBundleIdentifier</key><string>test.musicroom.stand</string><key>CFBundleName</key><string>Stand</string><key>CFBundleExecutable</key><string>stand</string><key>CFBundlePackageType</key><string>APPL</string></dict></plist>' > "$stand/Info.plist"
codesign -s - --force "$seen/Stand.app"
# as it starts at login, where Homebrew is not in the path
env -i HOME="$HOME" TMPDIR="$TMPDIR" MUSICROOM_BATTERY=1 PATH=/usr/bin:/bin:/usr/sbin:/sbin "$program" run >> "$seen/room.log" 2>&1 & room=$!
sleep 5
want "waits without a player" '"showing":false'
"$stand/MacOS/stand" player > "$seen/stand.log" & player=$!
sleep 10
echo "media-control says: $(media-control get | cut -c1-400)"
want "knows it is on battery" '"moving":true,"battery":true'
before=$(busy); sleep 5; echo "processor time in 5 s on battery: $(($(busy) - before))"
want "sees a real player" '"player":"Stand"'
want "sees it playing" '"playing":true'
want "has its cover" '"covers":2'
picture 5-real
"$program" play; sleep 3
want "pauses it" '"playing":false'
"$program" play; sleep 3
want "goes on" '"playing":true'
kill "$player"; sleep 4
echo "after the player: $(status | cut -c1-120)"
cat "$seen/stand.log"
"$program" stop; sleep 2
[ "$(pgrep -f "media-control stream" | wc -l)" -eq 0 ] && echo "ok   leaves nothing running" || { echo "BAD  media-control still runs"; bad=1; }
grep -qE "Failed to|error:|Error:|Unable to" "$seen/room.log" "$seen/app.log" && { echo "BAD  errors in the log"; bad=1; }
echo "--- room"; cat "$seen/room.log"; echo "--- settings"; cat "$seen/app.log"
rm -rf "$seen/home" "$seen/bin" "$seen/Stand.app"
exit $bad
