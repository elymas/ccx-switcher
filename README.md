# ccx — Claude Code backend switcher

A Bash launcher for **Claude Code** with local Ollama models, GLM (Z.AI),
or your existing Claude Code configuration. It requires the `claude` CLI.

## Install

```bash
# clone, then put ccx on your PATH
install -m 755 ccx ~/.local/bin/ccx     # or: cp ccx ~/.local/bin/ && chmod +x ~/.local/bin/ccx
```

Make sure `~/.local/bin` is on your `PATH`.

## Local Ollama

Start Ollama on `127.0.0.1:11434` with the app or `ollama serve`. Install only the models you need with
`ollama pull <model-id>`. Local sessions require no GLM setup.

| Command | Model ID | Suggested use |
|---|---|---|
| `ccx ollama code` | `huihui_ai/Qwen3.6-abliterated:35b` | Implementation (default) |
| `ccx ollama review` | `orcarouter/Qwen4-35B-A3B-abliterated:latest` | Code review |
| `ccx ollama quick` | `goekdenizguelmez/JOSIEFIED-Qwen3:8b-q8_0` | Short summaries |
| `ccx ollama vision` | `orcarouter/Qwen3.8-27B-Uncensored:q6_K` | Screenshots |

```bash
ccx ollama list                 # configured profiles, even when offline
ccx ollama                      # start a code session
ccx ollama review -- -p "Review the changes in this directory"
ccx ollama quick -- -p "Summarize this log: timeout on retry 3, success on retry 4"
ccx ollama vision -- -p "Read screenshot.png and describe the error"
```

### Startup and switching

1. `ccx ollama` selects `code`. It checks the server with `ollama list` and
   verifies the selected model with `ollama show`. Neither check preloads weights.
2. ccx launches Claude Code. Ollama loads the model on the first inference
   request if needed. A cold start can take about a minute. Run `ollama ps`
   in another terminal to see loaded models and their allocated context.
3. To switch profiles, exit Claude Code and start a new session, for example
   `ccx ollama review`. Choose a profile instead of passing `--model` or
   `--fallback-model`. ccx never pulls models or stops runners automatically.

### Context and permissions

Keep quick sessions short (40,960 maximum tokens including tools and output).
Claude may report 1M even when fewer tokens are available. ccx requests a
200k auto-compact window for the larger profiles. For quick it requests
25% of Claude's minimum 100k window and limits ordinary file reads and
output to 8,192 tokens each. These [Claude settings](https://code.claude.com/docs/en/env-vars)
do not allocate Ollama context or guarantee compaction. Use `/compact`
early, especially on servers with smaller allocations.
In local tests quick guessed a placeholder path and spent a long time
reasoning. Prefer code for edits and provide short inputs directly to quick.

The launcher sets the Anthropic base URL, placeholder token, model aliases
and subagent model in the child environment. It leaves Claude's permission
checks in place. Check `/status` if your settings override the endpoint or
model. Local inference still allows network access by tools and plugins.
Claude may print `unrecognized_model` for custom IDs even on successful calls.

## GLM setup (one-time)

Save your Z.AI GLM API key:

```bash
ccx glm setup sk-your-zai-key
```

Stored at `~/.ccx/.env.glm` (chmod 600) as `GLM_API_KEY=...`.

## GLM and existing Claude configuration

```bash
ccx glm        # All-GLM: main session runs on Z.AI GLM
ccx cc         # Existing Claude settings and environment
```

Extra args pass straight through to `claude`:

```bash
ccx glm -- --print            # pass-through claude args after --
ccx cc -- -p "Summarize README.md"
```

Both `glm` and `cc` launch `claude --dangerously-skip-permissions`.

## What GLM mode injects

| Env var | Value |
|---------|-------|
| `ANTHROPIC_BASE_URL` | `https://api.z.ai/api/anthropic` |
| `ANTHROPIC_AUTH_TOKEN` | your `GLM_API_KEY` |
| `ANTHROPIC_DEFAULT_OPUS_MODEL` | `glm-5.4[1m]` |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | `glm-5.4[1m]` |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | `glm-5.3-flash` |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | `1000000` |

The `[1m]` suffix is a Claude Code convention: it strips the suffix before sending
(`glm-5.4` goes over the wire) and treats the context window as 1M, which matches
GLM-5.4's native 1M context. Sending `glm-5.4[1m]` literally to the API fails (1211, Unknown Model).

Claude Code maps its opus/sonnet/haiku tiers to these GLM models.

## Notes

- `--dangerously-skip-permissions` skips all permission prompts. Use only in
  trusted directories.
- GLM-5.4 is served only on the GLM Coding Plan (Lite/Pro/Max). The pay-as-you-go
  API does not offer it yet; with such a key, switch back to `glm-5.3[1m]`.
- GLM-5.4 maps Claude Code `/effort` to thinking depth (default `max`).
  Use `/effort low` for small tasks to avoid long reasoning loops.
- Z.AI enforces low concurrency (≈1–3 in-flight requests on paid tiers).

## Tests

Run `bash -n ccx` and `bash tests/ccx.sh`. The suite uses a temporary HOME
and CLI stubs. No models or credentials are required.

For a live smoke test, run `bash tests/ollama.sh code` with jq and a running
Ollama server. Omit the profile to try all four in order. The test enables
Read and Edit in a temporary directory, checks the model ID and tool calls,
and compares the edited file against the expected result. It stops at the
first failure. See the [implementation notes](docs/ollama-plan.md).

## License

MIT
