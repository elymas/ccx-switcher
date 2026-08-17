# ccx — Claude Code backend switcher

A tiny launcher that runs **Claude Code** with a **GLM (Z.AI)** backend, mirroring
`moai glm` / `moai cc` / `moai cg`. One bash script, no dependencies beyond
`claude` (and `tmux` for hybrid mode).

## Install

```bash
# clone, then put ccx on your PATH
install -m 755 ccx ~/.local/bin/ccx     # or: cp ccx ~/.local/bin/ && chmod +x ~/.local/bin/ccx
```

Make sure `~/.local/bin` is on your `PATH`.

## Setup (one-time)

Save your Z.AI GLM API key:

```bash
ccx glm setup sk-your-zai-key
```

Stored at `~/.ccx/.env.glm` (chmod 600) as `GLM_API_KEY=...`.

## Usage

```bash
ccx glm        # All-GLM: main session runs on Z.AI GLM
ccx cc         # Claude only (no GLM)
ccx cg         # Hybrid: leader = Claude, teammates = GLM (must run inside tmux)
```

Extra args pass straight through to `claude`:

```bash
ccx glm -- --print            # pass-through claude args after --
ccx cc /some/project          # any claude arg
```

All modes launch `claude --dangerously-skip-permissions`.

| Command | Main session | tmux panes (teammates) | tmux required |
|---------|--------------|------------------------|---------------|
| `ccx cc`  | Claude  | Claude | no  |
| `ccx glm` | **GLM** | GLM    | no  |
| `ccx cg`  | Claude  | **GLM** | yes |

## What GLM mode injects

| Env var | Value |
|---------|-------|
| `ANTHROPIC_BASE_URL` | `https://api.z.ai/api/anthropic` |
| `ANTHROPIC_AUTH_TOKEN` | your `GLM_API_KEY` |
| `ANTHROPIC_DEFAULT_OPUS_MODEL` | `glm-5.3` |
| `ANTHROPIC_DEFAULT_SONNET_MODEL` | `glm-5.3` |
| `ANTHROPIC_DEFAULT_HAIKU_MODEL` | `glm-4.7` |
| `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | `1000000` (glm-5.3 is natively 1M context) |

`glm-5.3` takes no `[1m]` suffix — the Z.AI API rejects `glm-5.3[1m]` with error 1214
on a standard API key, and the plain id already serves 1M context.

Claude Code maps its opus/sonnet/haiku tiers to these GLM models. In `cg` mode the
same vars are pushed onto the tmux session (`tmux setenv`) so newly spawned panes
inherit GLM, while the leader pane stays on real Claude.

## Notes

- `--dangerously-skip-permissions` skips all permission prompts. Use only in
  trusted directories.
- Z.AI enforces low concurrency (≈1–3 in-flight requests on paid tiers).
- `cg` only sets up the environment. Spawning teammates is Claude Code's team
  feature, not this script.

## License

MIT
