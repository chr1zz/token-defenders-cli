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

This package runs headless only: all graphics are grey placeholders of the same size, music and sounds are left out.

Copyright © 2026 chrizz. All rights reserved.
