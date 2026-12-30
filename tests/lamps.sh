#!/bin/bash
# lamps.sh [PROGRAM] : which orders reach a pretend openhue, for core/hue.sh or the built-in version
here=$(cd "$(dirname "$0")/.." && pwd); run=("$here/core/hue.sh")
[ -z "${1:-}" ] || run=("$1" --tool hue)
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/.openhue"; : > "$work/.openhue/config.yaml"
printf '#!/bin/sh\nfor a in "$@"; do printf "<%%s>" "$a"; done >> "$HOME/calls"\n' > "$work/bin/openhue"; chmod +x "$work/bin/openhue"
good=0 bad=0
check() { # WANTED ORDER
    : > "$work/calls"
    env -u XDG_CONFIG_HOME HOME="$work" PATH="$work/bin:/usr/bin:/bin" "${run[@]}" set "$2" > /dev/null 2>&1; code=$?
    if [ "$(cat "$work/calls")" = "$1" ] && { [ -n "$1" ] || [ $code = 2 ]; }; then good=$((good + 1)); else bad=$((bad + 1)); echo "FAILED $2: $(cat "$work/calls") ($code)"; fi
}
check '<set><light><l-1><l_2><--cie-x><0.3><--cie-y><0.4><--transition-time><2s>' 'xy 0.3 0.4 l-1 l_2'
check '<set><light><3f2a><--temperature><300><--transition-time><2s>' 'ct 300 3f2a'
for no in 'ct 300' 'xy 0.3 0.4' 'ct 300 --help' 'ct 300 l1 -x' 'xy 0.3 0.4 -x l1' 'ct -5 l1' 'ct 300 *' 'ct 300 a;b' 'ct 300 $(id)' 'off l1' '' $'ct 300 l1\n--help' $'ct 300 l1\n' '--help ct 300 l1'; do check '' "$no"; done
echo "$good passed, $bad failed"
[ $bad = 0 ]
