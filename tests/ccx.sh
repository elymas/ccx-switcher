#!/usr/bin/env bash
# Offline checks. Never use real credentials or start a model.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp" PATH="$tmp:/usr/bin:/bin"
cat > "$tmp/ollama" <<'STUB'
#!/bin/bash
set -eu
[[ $OLLAMA_HOST == http://127.0.0.1:11434 ]]
case "$1" in
  list) [[ ${FAIL:-} != server ]] ;;
  show) [[ ${FAIL:-} != model && $2 == "$EXPECTED" ]] ;;
  *) exit 99 ;;
esac
STUB
cat > "$tmp/claude" <<'STUB'
#!/bin/bash
set -eu
touch "$HOME/launched"
printf '<%s>\n' "$@" > "$HOME/args"
case "$1" in
  --model)
    [[ $2 == "$EXPECTED" && $ANTHROPIC_BASE_URL == http://127.0.0.1:11434 ]]
    [[ $ANTHROPIC_AUTH_TOKEN == ollama && $ANTHROPIC_API_KEY == "" ]]
    [[ -z ${GLM_API_KEY+x} ]]
    if [[ $EXPECTED == *JOSIEFIED* ]]; then
      [[ $CLAUDE_CODE_AUTO_COMPACT_WINDOW == 100000 && $CLAUDE_AUTOCOMPACT_PCT_OVERRIDE == 25 ]]
      [[ $CLAUDE_CODE_MAX_OUTPUT_TOKENS == 8192 && $CLAUDE_CODE_FILE_READ_MAX_OUTPUT_TOKENS == 8192 ]]
    else
      [[ $CLAUDE_CODE_AUTO_COMPACT_WINDOW == 200000 ]]
    fi
    [[ -z ${CLAUDE_CODE_USE_VERTEX+x} && -z ${CLAUDE_CODE_OAUTH_TOKEN+x} ]]
    for var in ANTHROPIC_MODEL ANTHROPIC_DEFAULT_OPUS_MODEL ANTHROPIC_DEFAULT_SONNET_MODEL \
      ANTHROPIC_DEFAULT_HAIKU_MODEL ANTHROPIC_DEFAULT_FABLE_MODEL CLAUDE_CODE_SUBAGENT_MODEL; do
      [[ ${!var} == "$EXPECTED" ]]
    done
    [[ $CLAUDE_CODE_SUBAGENT_MODEL_FORCE == 1 ]]
    ;;
  --dangerously-skip-permissions)
    if [[ $EXPECTED == glm ]]; then
      [[ $ANTHROPIC_BASE_URL == https://api.z.ai/api/anthropic && $ANTHROPIC_AUTH_TOKEN == test-key ]]
      [[ $ANTHROPIC_DEFAULT_OPUS_MODEL == 'glm-5.4[1m]' && $ANTHROPIC_DEFAULT_HAIKU_MODEL == glm-5.3-flash ]]
    else
      [[ $ANTHROPIC_BASE_URL == inherited ]]
    fi ;;
  *) exit 98 ;;
esac
STUB
chmod +x "$tmp/claude" "$tmp/ollama"
reject() {
  rm -f "$tmp/launched"
  if ./ccx "$@" > /dev/null 2>"$tmp/error"; then echo "unexpected success: $*"; exit 1; fi
  [[ ! -e "$tmp/launched" ]]
  grep -q '^ccx:' "$tmp/error"
}
export EXPECTED=cc ANTHROPIC_BASE_URL=inherited
./ccx cc -- --print
diff -u <(printf '%s\n' '<--dangerously-skip-permissions>' '<--print>') "$tmp/args"
reject glm
./ccx glm setup test-key
EXPECTED=glm ./ccx glm
echo 'exit 33' > "$tmp/.ccx/.env.glm"
export OLLAMA_HOST=http://remote GLM_API_KEY=secret ANTHROPIC_AUTH_TOKEN=secret ANTHROPIC_API_KEY=secret
export CLAUDE_CODE_AUTO_COMPACT_WINDOW=1000000 CLAUDE_CODE_USE_VERTEX=1 CLAUDE_CODE_OAUTH_TOKEN=secret
./ccx ollama list > "$tmp/list"
check_profile() {
  EXPECTED=$2
  grep -F "$EXPECTED" "$tmp/list" >/dev/null
  ./ccx ollama "$1" -- -p 'two words' '' -- 'literal *'
  diff -u <(printf '<%s>\n' --model "$EXPECTED" -p 'two words' '' -- 'literal *') "$tmp/args"
}
check_profile review orcarouter/Qwen4-35B-A3B-abliterated:latest
check_profile quick goekdenizguelmez/JOSIEFIED-Qwen3:8b-q8_0
check_profile vision orcarouter/Qwen3.8-27B-Uncensored:q6_K
check_profile code huihui_ai/Qwen3.6-abliterated:35b
./ccx ollama
./ccx ollama -p hello
reject ollama typo
reject ollama review -- --model opus
reject ollama --fallback-model=opus
FAIL=server reject ollama
FAIL=model reject ollama
echo "ccx tests passed"
