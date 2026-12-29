#!/bin/sh
# covers.sh recent KEEP | remember FILE KEEP [ALBUM] | folder DIR
store="${XDG_CACHE_HOME:-${HOME:?}/.cache}/musicroom/covers"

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
folder)
    find -L "$2" -maxdepth 4 -type f \( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' -o -iname '*.avif' -o -iname '*.gif' -o -iname '*.bmp' \) -size -64M 2>/dev/null | head -n 20000 | sort
    ;;
esac
