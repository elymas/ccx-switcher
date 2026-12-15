#!/usr/bin/env bash
# Opt-in integration test with real Claude Code and Ollama. Requires jq.
set -euo pipefail
launcher=$(cd "$(dirname "$0")/.." && pwd -P)/ccx
command -v jq >/dev/null
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
export CLAUDE_CONFIG_DIR="$tmp/config" CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC=1
if [ "$#" = 0 ]; then set -- code review quick vision; fi
for profile in "$@"; do
  model=$("$launcher" ollama list | awk -v p="$profile" '$1 == p { print $2 }')
  [[ -n "$model" ]] || { echo "Unknown profile: $profile" >&2; exit 1; }
  token="sample-$RANDOM-$RANDOM"
  printf "print('%s-OLD')\n" "$token" > sample.py
  "$launcher" ollama "$profile" -- --bare --strict-mcp-config --no-session-persistence \
    --tools Read,Edit --allowedTools Read,Edit --max-turns 6 --verbose --output-format stream-json \
    --system-prompt "Use the provided tools. Be concise." \
    -p "Read $(pwd -P)/sample.py with Read. Use Edit to replace OLD with NEW. Read again and return the file content." > events
  jq -se --arg model "$model" '
    (last | .type == "result" and .is_error == false and (.modelUsage | has($model))) and
    ([.[] | select(.type=="assistant") | .message.content[] | select(.type=="tool_use") | .name]
      | index(["Read","Edit","Read"]) != null)' events >/dev/null
  diff -u <(printf "print('%s-NEW')\n" "$token") sample.py
  echo "$profile passed"
done
