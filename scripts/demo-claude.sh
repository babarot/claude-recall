#!/usr/bin/env bash
# Records demo/claude-*.gif: the plugin's mod in the real Claude Code (CLAUDE,
# by default the claude on PATH), started on the demo archive and talking to
# demo/fakeapi instead of the Anthropic API, each in dark and in light. With
# "ja", the conversations are in Japanese and the GIFs, dark only, go to demo/ja
# (not committed). See demo/README.md.
set -euo pipefail

lang=${1:-en}
case $lang in
  en) suffix= ;;
  ja) suffix=-ja; mkdir -p demo/ja ;;
  *) echo "usage: $0 [en|ja]" >&2; exit 2 ;;
esac

# A mise shim finds no mise config in the demo's home and would run
# demo/bin/claude instead, so skip those.
claude=${CLAUDE:-}
if [ -z "$claude" ]; then
  while IFS= read -r c; do
    if [ "$(basename "$(realpath "$c")")" != mise ]; then
      claude=$c
      break
    fi
  done < <(type -aP claude)
fi
if [ -z "$claude" ]; then
  echo "demo:claude needs Claude Code: set CLAUDE or put claude on PATH" >&2
  exit 1
fi
api=${DEMO_API:-127.0.0.1:47123}
# The light recordings run beside the dark ones, on the next port.
light_api=${api%:*}:$((${api##*:} + 1))

go build -o demo/.out/bin/recall ./cmd/recall
go build -o demo/.out/fakeapi ./demo/fakeapi
go build -o demo/.out/gen ./demo/gen

pids=()
trap 'kill "${pids[@]}" 2>/dev/null || true' EXIT
demo/.out/fakeapi -addr "$api" -lang "$lang" &
pids+=($!)

export RECALL_DEMO_CLAUDE="$claude" RECALL_DEMO_PLUGIN="$PWD/plugin"
version=$("$claude" --version | cut -d' ' -f1)

light=
if [ "$lang" = en ]; then
  demo/.out/fakeapi -addr "$light_api" &
  pids+=($!)
  (
    for scene in band search command; do
      scripts/demo-light.sh "demo/claude-$scene.tape" -api "$light_api" -claude-version "$version"
    done
  ) &
  light=$!
  pids+=("$light")
fi
for scene in band search command; do
  demo/.out/gen -lang "$lang" -api "$api" -claude-version "$version" >/dev/null
  vhs "demo/claude-$scene$suffix.tape"
done
if [ -n "$light" ]; then
  wait "$light"
fi
