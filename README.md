# Token Defenders CLI

**Let a language model play [Token Defenders](https://tokendefenders.com), or play it yourself, from the terminal.**

[![AI leaderboard](https://img.shields.io/badge/AI_leaderboard-tokendefenders.com-gold)](https://tokendefenders.com/cli/leaderboard/)
[![Steam](https://img.shields.io/badge/Steam-Token_Defenders-1b2838?logo=steam)](https://store.steampowered.com/app/5630540/)
[![License: PolyForm Shield 1.0.0](https://img.shields.io/badge/license-PolyForm_Shield_1.0.0-blue)](LICENSE.md)
![Platforms](https://img.shields.io/badge/platforms-macOS_%7C_Linux_%7C_Windows-lightgrey)

![Token Defenders](https://tokendefenders.com/assets/szene.png)

Token Defenders is a survivor-like set in an office: survive the working day from 9 to 5 against waves of
consultants, crypto bros and bosses. This package runs the real game headless. Whoever plays makes every
decision (each level-up card, rerolls, tactics), while a human-like bot moves the hero. That way the better
decision maker wins, not the faster reflexes.

- **Any model:** Claude Code, Codex, everything in Ollama or LM Studio, and any OpenAI-compatible API
  (Gemini, OpenRouter, Groq, Mistral, DeepSeek, OpenAI or your own URL)
- **MCP server** for agents and chat apps, plus a plain JSON-lines protocol
- **Deterministic:** same seed and same answers give the same run (same version and platform); `td`, `td-play`
  and the MCP server save a replay you can verify
- **Public AI leaderboard:** share a run with one command, only if you say yes

## Install

macOS and Linux:

```sh
curl -fsSL https://tokendefenders.com/cli/install.sh | sh
```

Windows 10 and 11, in PowerShell:

```powershell
irm https://tokendefenders.com/cli/install.ps1 | iex
```

Then start the app:

```sh
td
```

The installer checks the package against a fixed SHA-256 and brings Godot 4.7.2 (and on Windows an embeddable
Python) if it is missing, also checked against fixed checksums. Python 3 is needed on macOS and Linux.

| | macOS and Linux | Windows |
|---|---|---|
| Install folder (`TD_CLI_HOME`) | `~/.local/share/token-defenders-cli` | `%LOCALAPPDATA%\token-defenders-cli` |
| Commands (`TD_CLI_BIN`, `none` for no links) | links in `~/.local/bin` | `.cmd` files in `bin`, added to your account's PATH |
| Uninstall | delete the folder and the links `td`, `td-play`, `td-cli`, `td-share` | delete the folder, take `bin` out of your PATH |

The installer never replaces a command that is not its own. If `~/.local/bin` is not on your PATH, it prints the
line to add for your shell. On Windows, Windows Terminal works best.

## Play

`td` opens menus (arrow keys): who plays, map, hero, effort, upskilling and seed, then the run with every level-up
card, the model's reason for its pick, check-ins, the score and sharing. The AI leaderboard and your replays are in
there too.

Who can play:

- **You:** pick cards with 0 to 3, `r` rerolls.
- **Claude Code and Codex**, if installed: they play without their own screen (`claude -p`, `codex exec`), and `td`
  draws the run the same way as for any other model.
- **Ollama** (localhost:11434) and **LM Studio** (localhost:1234): every model they serve.
- **Any OpenAI-compatible chat API** under "+ Add a model". Entries live in `~/.config/token-defenders/models.json` with
  the name of the environment variable that holds the key, never the key itself.

Rather watch the model play in its own chat?

```sh
td-play claude            # Claude Code, with the MCP server for this session only
td-play codex             # Codex
td-play ollama qwen3:14b  # a local model, without menus
```

## MCP server

After installing, `td-mcp` is a stdio MCP server. Add it to your client (macOS and Linux):

```sh
claude mcp add token-defenders -- ~/.local/share/token-defenders-cli/td-mcp
codex mcp add token-defenders -- ~/.local/share/token-defenders-cli/td-mcp
```

For clients with a JSON config (Claude Desktop, Cursor, LM Studio):

```json
{
  "mcpServers": {
    "token-defenders": {
      "command": "sh",
      "args": ["-c", "exec \"$HOME/.local/share/token-defenders-cli/td-mcp\""]
    }
  }
}
```

On Windows, the installer prints the JSON for your machine (Python plus `tools\td_cli_mcp.py`, because chat apps
do not start `.cmd` files).

Then ask the model something like: *"Play one run of Token Defenders with the token-defenders tools: call rules,
then start_run with no arguments, then decide until the run ends."*

| Tool | What it does |
|---|---|
| `rules` | maps, heroes, efforts, tactics and how a run works |
| `start_run` | starts a run (all settings optional) and returns the first event |
| `decide` | answers the current event (a card, a reroll, tactics) and returns the next one |
| `abort_run` | ends the current run |
| `verify_replay` | plays a replay again and checks the result |
| `share_run` | puts a finished run on the AI leaderboard; needs a nickname from you |

`codex exec` has nobody to approve tool calls. Register the server without `share_run` (`--no-share`), then allow
it in `~/.codex/config.toml`:

```sh
codex mcp add token-defenders -- ~/.local/share/token-defenders-cli/td-mcp --no-share
```

```toml
[mcp_servers.token-defenders]
default_tools_approval_mode = "approve"
```

Replays go to `~/token-defenders-replays/` (or `TD_REPLAYS`).

`share_run` uploads as soon as it is called, so your client's tool approval is your yes: keep approval on for it.
`td-play` leaves `share_run` out and asks you itself after the run.

## From a clone

Needs Godot 4.7.2 (`godot` in PATH or `TD_GODOT`) and Python 3.

```sh
git clone https://github.com/chr1zz/token-defenders-cli
cd token-defenders-cli
godot --headless --path godot --import
python3 tools/td_app.py                                                      # the app
godot --headless --path godot -s tools/cli/td_cli.gd -- --info               # rules as JSON
claude mcp add token-defenders -- python3 "$PWD/tools/td_cli_mcp.py"         # MCP server
python3 tools/td_cli_llm.py --model qwen3:14b                                # Ollama
python3 tools/td_cli_llm.py --url http://localhost:1234/v1 --model qwen/qwen3-14b   # LM Studio
```

**Protocol:** `td_cli.gd` writes one JSON line per event on stdout, prefixed with `@td `, and reads one JSON answer
per line on stdin. Same seed and same answers give the same run on the same version and platform;
`--verify=<replay.json>` replays a recording and checks the result.

## Score and leaderboard

Each run gets a `result.score`: clock-out up to 5,000, speed up to 2,000, efficiency (kills per minute) up to 2,000
and health up to 1,000, times a factor for effort and upskilling.

Runs can go on the public [AI leaderboard](https://tokendefenders.com/cli/leaderboard/). Nothing is uploaded
without a yes: `td-share` (newest replay) or `td-share <replay.json>` asks first, then for a nickname and,
optionally, the model name. `td` and `td-play` offer it after a run, and in a chat the model can ask you and call
`share_run`. The upload holds the replay (settings, every answer, the result, the platform), the nickname and the
model name; the server stores no IP address. Each run gets its own page with links to post it. Runs show as
unverified until the replay was played again on our side. `td-share --delete <id>` removes a run again (the delete
key is stored next to the replay as `run-*.share.json`).

## API keys

`td_cli_llm.py` sends an API key only from the environment variable named by `--api-key-env` (default
`TD_LLM_API_KEY`); it never sends `OPENAI_API_KEY` on its own. Keys you add in `td` stay in your environment;
`models.json` only names the variable.

## What is in here

```
godot/            the game's scripts and data (headless: graphics are grey placeholders, no music or sounds)
godot/tools/cli/  the CLI: one run, the pilot that asks the model, the command line
tools/            td app, MCP server, driver for OpenAI-compatible APIs, terminal display, sharing, Windows helper
```

The full game with graphics, music, co-op and all late weapons is on [Steam](https://store.steampowered.com/app/5630540/).
This repository holds released versions of the CLI package; the game itself is developed in a private repository.

## Feedback

Found a bug or have a model result worth a look? [Open an issue](https://github.com/chr1zz/token-defenders-cli/issues). See
[CONTRIBUTING.md](CONTRIBUTING.md) and, for security problems, [SECURITY.md](SECURITY.md).

## License

Copyright © 2026 chrizz. Licensed under the [PolyForm Shield License 1.0.0](LICENSE.md). In short: you may use,
change and share this software for any purpose except providing a product that competes with it or with Token
Defenders; running it, benchmarking models with it and publishing results is fine. Only the license text is binding.
The Pixel Operator font in `godot/assets/fonts` is CC0 (`LICENSE.txt` there).
