#!/bin/sh
# covers.sh recent KEEP | remember FILE KEEP [ALBUM] | folder DIR | fetch URL
store="${XDG_CACHE_HOME:-${HOME:?}/.cache}/musicroom/covers"

most=52428800

# players name all sorts of files as the cover, only real pictures of a sane size get in
picture() {
    [ -f "$1" ] && [ -s "$1" ] && [ "$(wc -c < "$1")" -le "$most" ] || return 1
    case "$(head -c 12 -- "$1" | od -An -tx1 | tr -d ' \n')" in
    ffd8ff* | 89504e470d0a1a0a* | 47494638* | 424d* | 52494646????????57454250 | ????????66747970*) return 0 ;;
    *) return 1 ;;
    esac
}

recent() {
    ls -t -- "$store" 2>/dev/null | grep -xE '[0-9a-f]{32}' | head -n "$1" | while IFS= read -r name; do
        album=
        [ -e "$store/$name.album" ] && IFS= read -r album < "$store/$name.album"
        printf '%s\t%s\n' "$store/$name" "$album"
    done
}

case "$1" in
recent)
    recent "$2"
    ;;
remember)
    picture "$2" || exit 1
    mkdir -p -- "$store" && sum=$(md5sum < "$2") && sum=${sum%% *} || exit 1
    if [ -e "$store/$sum" ]; then
        touch -- "$store/$sum"
    else
        part="$store/$sum.$$.part"
        cp -- "$2" "$part" && mv -- "$part" "$store/$sum" || exit 1
    fi
    [ -z "$4" ] || { printf '%s' "$4" | tr '\n\t' '  '; echo; } > "$store/$sum.album"
    ls -t -- "$store" | grep -xE '[0-9a-f]{32}' | tail -n +"$(($3 + 1))" | while IFS= read -r old; do
        rm -f -- "${store:?}/${old:?}" "${store:?}/${old:?}.album"
    done
    recent "$3"
    ;;
fetch)
    # the player may delete or reuse its own file, so this one is a copy
    now="${store%/covers}/now"
    part="$now/$$.part"
    mkdir -p -- "$now"
    trap 'rm -f -- "$part"' EXIT
    trap 'exit 1' INT TERM HUP
    case "$2" in
    /*) picture "$2" && cp -- "$2" "$part" ;;
    http://* | https://*) curl -sSfL --proto '=http,https' --max-time 20 --max-filesize 20M -A music-room/1 -o "$part" -- "$2" ;;
    data:image/*\;base64,*) printf '%s' "${2#*,}" | base64 -d > "$part" ;;
    *) exit 1 ;;
    esac || exit 1
    picture "$part" || exit 1
    sum=$(md5sum < "$part") && sum=${sum%% *} || exit 1
    mv -- "$part" "$now/$sum"
    ls -t -- "$now" | grep -xE '[0-9a-f]{32}' | tail -n +9 | while IFS= read -r old; do
        rm -f -- "${now:?}/${old:?}"
    done
    printf '%s\n' "$now/$sum"
    ;;
folder)
    find -L "$2" -maxdepth 4 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.avif' -o -iname '*.gif' -o -iname '*.bmp' \) -size -64M 2>/dev/null | head -n 20000 | sort
    ;;
esac
