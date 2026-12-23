# Command Prompt (Kids) v0.1.0

A natural-language Windows command prompt written in [Blood](https://blood-lang.org).

![Command Prompt (Kids) demo](https://github.com/ruletz/cmdk/releases/download/v0.1.0/demo.gif)

## Highlights

- **Plain English to real `cmd.exe`**: a free AI turns intent into real cmd commands; literal commands, aliases and common intents skip the AI entirely.
- **Works immediately**: keyless Pollinations `openai-fast` by default, or `openrouter/free` automatically when `OPENROUTER_API_KEY` is set and no config exists. No setup runs inside the app.
- **Models and keys in `/settings`**: `/model`, `/key`, `/provider`, `/endpoint`, and `/auto <url>` to let a model inspect an endpoint's `/models`, translate the config and verify it with a live request.
- **Asks, never refuses**: high-impact commands ask a plain inline `y/n` question (for example `Delete all .tmp files in this folder? y/n`). Set `"confirm_risky": false` to skip questions.
- **Real output**: the exit code, directory and output of every command are fed back to the model for follow-ups.
- **Looks like cmd**: real default-size `cmd.exe` window, black chrome, custom header (`Command Prompt (Kids) [Version 0.1.0]` / `(c) 2026 ruletz. All rights reserved.`), and no extra status markers unless `/verbose on`.
- **MSI installer**: installs the app, shortcuts, aliases and App Paths. Start Menu shortcuts for `cmd`, `cmdk`, `console`, `terminal` and `Command Prompt (Kids)` use the cmd.exe icon and have **Run as administrator** enabled. `cmd` is a Windows Search name only; `cmdk`, `console` and `terminal` also work from Win+R.

## Install

1. Download `cmdkids-0.1.0-x64.msi` and run it.
2. Search Windows for `cmd`, `cmdk`, `console`, `terminal` or `Command Prompt (Kids)`.
3. Unattended: `msiexec /i cmdkids-0.1.0-x64.msi /qn`.

A per-user zip (`install.ps1`) is included as a fallback. Requirements: 64-bit Windows 10/11 and `curl.exe`.

## Notes

- Built with Blood 0.0.19 on Windows x86-64. Rebuild with `scripts\build.ps1`; test with `blood test` and `tests\smoke.ps1`.
- Interactive commands that wait for typing are not supported. Direct `cd` persists; `set` and compound `cd` do not.
- API keys saved through `/settings` are stored in `%APPDATA%\cmdkids\config.json`; prefer `OPENROUTER_API_KEY` if you do not want a key on disk.
