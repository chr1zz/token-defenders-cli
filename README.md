# Token Defenders CLI

Play Token Defenders from the command line with a language model. The model makes the decisions (hero, map, effort,
every level-up card, rerolls, tactics); a human-like bot moves the hero. Needs Godot 4.7.2 (`godot` in PATH or
`TD_GODOT`) and Python 3.

    godot --headless --path godot --import
    godot --headless --path godot -s tools/cli/td_cli.gd -- --info
    claude mcp add token-defenders -- python3 tools/td_cli_mcp.py
    python3 tools/td_cli_llm.py --model qwen3:14b                       # local model via Ollama
    python3 tools/td_cli_llm.py --url http://localhost:1234/v1 --model qwen/qwen3-14b   # LM Studio

Protocol: one JSON line per event on stdout, prefixed with `@td `; one JSON answer per line on stdin. Same seed and
same answers give the same run; `--verify=<replay.json>` replays a recording and checks the result.

`td_cli_llm.py` sends an API key only from the environment variable named by `--api-key-env` (default
`TD_LLM_API_KEY`); it never sends `OPENAI_API_KEY` on its own.

This package runs headless only: all graphics are grey placeholders of the same size, music and sounds are left out.

## License

Copyright © 2026 chrizz. Licensed under the PolyForm Shield License 1.0.0 (`LICENSE.md`). In short: you may use,
change and share this software for any purpose except providing a product that competes with it or with Token
Defenders; running it, benchmarking models with it and publishing results is fine. Only the license text is binding.
The Pixel Operator font in `godot/assets/fonts` is CC0 (`LICENSE.txt` there).
