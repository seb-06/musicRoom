#!/bin/sh
# hue.sh lamps | set ORDER...    an order is "xy X Y LAMP..." or "ct MIREK LAMP..."
for cli in openhue "$HOME/.local/bin/openhue" "$HOME/go/bin/openhue" /home/linuxbrew/.linuxbrew/bin/openhue; do
    command -v "$cli" > /dev/null 2>&1 && break
    cli=
done
[ -n "$cli" ] || exit 3

[ -e "$XDG_CONFIG_HOME/openhue/config.yaml" ] || unset XDG_CONFIG_HOME
[ -n "$XDG_CONFIG_HOME" ] || [ -e "$HOME/.openhue/config.yaml" ] || exit 4

case "$1" in
lamps)
    exec timeout 12 "$cli" get light --json
    ;;
set)
    shift
    failed=0
    set -f
    for order in "$@"; do
        printf '%s' "$order" | tr '\n' '!' | grep -qxE '(ct [0-9]+|xy [0-9.]+ [0-9.]+)( [A-Za-z0-9_][A-Za-z0-9_-]*)+' || exit 2
        # shellcheck disable=SC2086
        set -- $order
        case "$1" in
        xy)
            x=$2 y=$3
            shift 3
            timeout 12 "$cli" set light "$@" --cie-x "$x" --cie-y "$y" --transition-time 2s || failed=1
            ;;
        ct)
            warmth=$2
            shift 2
            timeout 12 "$cli" set light "$@" --temperature "$warmth" --transition-time 2s || failed=1
            ;;
        esac
    done
    exit "$failed"
    ;;
esac
