#!/bin/bash
# covers.sh [PROGRAM] : what may become a cover and what may not, for core/covers.sh or the built-in version
here=$(cd "$(dirname "$0")/.." && pwd); run=("$here/core/covers.sh")
[ -z "${1:-}" ] || run=("$1" --tool covers)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT; export XDG_CACHE_HOME=$work/cache
good=0 bad=0
check() { # NAME yes|no COMMAND...
    local name=$1 want=$2 got=no; shift 2
    out=$(timeout 10 "${run[@]}" "$@" 2>/dev/null); code=$?
    if [ $code = 0 ] && [ -n "$out" ]; then got=yes; fi
    if [ $got = "$want" ] && [ $code != 124 ]; then good=$((good + 1)); else bad=$((bad + 1)); echo "FAILED $name: $got ($code)"; fi
}
png=$here/assets/crate.png
cp "$png" "$work/a cover; rm -rf \$HOME.jpg"
printf '<svg xmlns="http://www.w3.org/2000/svg"><image href="file:///etc/passwd"/></svg>' > "$work/x.svg"
cp "$work/x.svg" "$work/x.png"
: > "$work/empty.png"; mkfifo "$work/pipe.png"; ln -s /dev/zero "$work/endless.png"; ln -s "$png" "$work/link.png"; mkdir "$work/folder.png"
{ head -c 8 "$png"; head -c 60000000 /dev/zero; } > "$work/huge.png"
for what in fetch remember; do
    more=(); [ $what = fetch ] || more=(5 "Artist: Album")
    check "$what picture" yes $what "$png" "${more[@]}"
    check "$what odd name" yes $what "$work/a cover; rm -rf \$HOME.jpg" "${more[@]}"
    check "$what link" yes $what "$work/link.png" "${more[@]}"
    for no in x.svg x.png empty.png pipe.png endless.png folder.png huge.png missing.png; do check "$what $no" no $what "$work/$no" "${more[@]}"; done
    check "$what passwd" no $what /etc/passwd "${more[@]}"
    check "$what endless" no $what /dev/zero "${more[@]}"
    check "$what option" no $what --help "${more[@]}"
done
check "data" yes fetch "data:image/png;base64,$(head -c 3000 "$png" | base64 -w0)"
check "data svg" no fetch "data:image/svg+xml;base64,$(base64 -w0 < "$work/x.svg")"
check "file address" no fetch "file:///etc/passwd"
check "other protocol" no fetch "ftp://127.0.0.1/x.png"
check "nobody there" no fetch "http://127.0.0.1:9/x.png"
left=$(find "$XDG_CACHE_HOME" -type f ! -name '*.album' | while read -r f; do cmp -s "$f" "$png" || head -c 4 "$f" | LC_ALL=C grep -qa PNG || echo "$f"; done)
[ -z "$left" ] || { bad=$((bad + 1)); echo "FAILED left behind: $left"; }
[ "$(du -sm "$work/cache" | cut -f1)" -lt 20 ] || { bad=$((bad + 1)); echo "FAILED too much on disk"; }
echo "$good passed, $bad failed"
[ $bad = 0 ]
