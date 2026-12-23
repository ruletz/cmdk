# Command Prompt (Kids) v0.1.0

The first release of **Command Prompt (Kids)** — a natural-language Windows command prompt written in [Blood](https://blood-lang.org).

![Command Prompt (Kids) demo](https://github.com/ruletz/cmdk/releases/download/v0.1.0/demo.gif)

## Highlights

- **Plain English → real `cmd.exe`**: a free model translates intent to one JSON action (`run`, `ask`, `reply`, `none`); the app runs the command and shows the real output.
- **Fast where it matters**: literal `cmd` commands, `ls`/`pwd`/`cat`-style aliases, and common instant intents (`list files`, `show my ip`, `open notepad`, `go to desktop`, `make a folder called …`, disk space, date/time, …) skip the network entirely. Repeated safe translations are cached for the session.
- **Simple questions until confident**: short `y/n` or few-word choices. A yes/no question with a proposed command is resolved locally: `y` runs immediately and `n` cancels immediately.
- **Real `cmd` output goes back to the model**: follow-ups like "what did that error mean?" use the actual exit code and output of the previous command.
- **Free out of the box**: keyless Pollinations `openai-fast` preset and fast OpenRouter `openrouter/free` preset (uses `OPENROUTER_API_KEY` automatically).
- **Models and keys in settings**: `/settings`, `/model`, `/key`, `/provider`, `/endpoint`; optional setup wizard on first run.
- **Model-driven endpoint auto-config**: `/auto <url>` or Setup option 3 lists `/models`, asks a model to pick and translate the config, restricts OpenRouter to free models, and verifies the pick with a live request (skipping tool-only or broken models).
- **Windows Search aliases**: installs Start Menu shortcuts and App Paths for `cmdk`, `console`, `terminal`, and `Command Prompt (Kids)`, plus `console.exe`/`terminal.exe` hard links.
- **Safety for kids**: hard blocks for formatting drives, deleting Windows, disabling security, download-and-execute, credential theft, admin-account changes and fork bombs; deterministic confirmations for deleting files, killing programs, shutdown, registry/service/network/power/scheduled-task changes, arbitrary PowerShell, and more.

## Install

1. Download `cmdkids-0.1.0-windows-x86_64.zip` and extract it.
2. Run `pwsh -File .\install.ps1` (no admin rights needed).
3. Search Windows for **`cmdk`**, **`console`**, or **`terminal`**, or press `Win+R` and type one of them.

Requirements: 64-bit Windows 10/11; `curl.exe` (ships with Windows 10 1803+ / Windows 11) for HTTPS.

## Notes

- Built with Blood 0.0.19 on Windows x86-64. Source is in the repository; run `scripts\build.ps1` to rebuild, `blood test` plus `tests\smoke.ps1` to test.
- Interactive commands that wait for typing are not supported. Direct `cd` persists; `set` and compound `cd` do not.
- Free endpoints can be slow or rate-limited; the local fast paths and cache exist for that reason.
- API keys saved through setup/settings are stored in `%APPDATA%\cmdkids\config.json`; prefer `OPENROUTER_API_KEY` if you do not want a key on disk.
- The risk classifier is a safety layer, not a sandbox; review the command shown before confirming.

SHA-256 checksums are attached as `SHA256SUMS.txt`.

**Full changelog:** initial release.
