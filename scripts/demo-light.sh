#!/usr/bin/env bash
# Records the light twin of a demo tape: demo/tui.tape to demo/tui-light.gif,
# on a light demo of its own, so it can run beside the dark recording. The tape
# is the same but for its Output, its Theme and the demo it sources, so the two
# GIFs cannot drift apart. Further arguments go to demo/gen. See demo/README.md.
set -euo pipefail

tape=${1:?usage: $0 demo/<name>.tape [gen flags]}
shift
name=$(basename "$tape" .tape)
out=demo/.out/light
mkdir -p "$out"

tmp=$(cd "${TMPDIR:-/tmp}" && pwd -P)
go run ./demo/gen -light -out "$tmp/claude-recall-demo-light" -env "$out/env.sh" "$@" >/dev/null

sed -e "s|^Output .*|Output demo/$name-light.gif|" \
    -e 's|^Set Theme .*|Set Theme "Catppuccin Latte"|' \
    -e "s|demo/.out/env.sh|$out/env.sh|" "$tape" >"$out/$name.tape"
vhs "$out/$name.tape"
