# Command Prompt (Kids)

**A friendly Windows command prompt that understands plain English.** Type what you want; a free AI model translates your intent into a real `cmd.exe` command, the app runs it, and the real output comes back. Literal `cmd` commands and common requests skip the AI completely and run at native speed.

Written from scratch in [Blood](https://blood-lang.org) (0.0.19, Windows x86-64). Source and releases: <https://github.com/ruletz/cmdk>.

![Command Prompt (Kids) running in a real default-size cmd.exe window: an instant "list files", an AI-translated search for the largest files, a y/n question, and the real cmd output](docs/demo.gif)

```
Command Prompt (Kids) [Version 0.1.0]
(c) 2026 ruletz. All rights reserved.

C:\Users\me\Downloads> show me the 5 largest files here
1:movie.mkv
2:game-setup.exe
...
C:\Users\me\Downloads> delete all the tmp files here
Delete all .tmp files in this folder? y/n y
C:\Users\me\Downloads> ls
 Volume in drive C has no label.
...
```

## What it does

- **Natural language → `cmd.exe`.** The AI is a middleman: it returns one JSON action (`run`, `ask`, `reply`, `none`), and the app executes real commands in `cmd.exe` and shows the real output.
- **Asks simple questions until confident.** Ambiguous or risky requests get a short `y/n` or few-word choice. Yes/no questions stay on one line with a plain `y/n` prompt, e.g. `Delete all .tmp files in this folder? y/n y`: answering `y` runs the proposed command immediately without another AI roundtrip; `n` or Enter cancels. By default only cmd-like output is printed; `/verbose on` adds status lines such as `fast: dir`, `ai 814ms: dir ...`, `confirmed: del ...` and any model explanation.
- **Sends `cmd` output back.** Every command's exit code, directory and output are fed into the conversation, so follow-ups like "what did that error mean?" work from the real output.
- **Nearly `cmd`-fast where it matters.**
  - Literal commands (`dir`, `ipconfig /all`, `ping google.com`, pipes, `&&`, …) run directly, no network.
  - Unix-style conveniences (`ls`, `pwd`, `clear`, `cat`, `rm`, `cp`, `mv`, `mkdir -p`) are translated locally.
  - Common plain-English requests (list files, where am I, show my IP, date/time, open Notepad/Calculator, go to Desktop/Downloads, make a folder, disk space, …) are **instant intents** that never call a model.
  - Repeated safe requests are served from a per-session translation cache.
  - AI requests are small (`temperature: 0`, low `max_tokens`, concise history, no reasoning tokens for free OpenRouter models, throughput-sorted OpenRouter routing) and retry once on transient network/429/5xx errors.
  - Typical timings on a normal connection: raw/instant commands ~40–100 ms; AI translations ~0.7–2.5 s when the free endpoint is healthy. Slow free endpoints are the reason the local fast paths exist.
- **Free model out of the box.** Setup offers a keyless free model (Pollinations `openai-fast`). If you have a free OpenRouter key, `openrouter/free` is much faster and is one Enter away. `OPENROUTER_API_KEY` in your environment is used automatically when no key is saved.
- **Other models in settings.** `/settings` lets you change provider, model id, API key, endpoint, timeout, fast-path mode, safety confirmations and verbosity. `/model`, `/key`, `/provider`, `/endpoint` also work as one-liners.
- **Model-driven endpoint auto-config.** `/auto <url>` (or Setup option 3, or Settings option 4) fetches the endpoint's `/models`, has a free selector model choose the right model, translates the endpoint into config values, then **tests the chosen model with a tiny live request** and falls through to the next candidate if it is tool-only, rate-limited or broken. On OpenRouter only free models are considered.
- **Windows Search aliases with admin.** The installer creates Start Menu shortcuts and App Paths for **`cmdk`**, **`cmd`**, **`console`**, **`terminal`** and **Command Prompt (Kids)**, plus `console.exe`, `terminal.exe` and `cmd.exe` hard links. The shortcuts use the cmd.exe logo and have **Run as administrator** enabled, so launching any of those names from Windows Search opens an elevated Command Prompt (Kids) after the UAC prompt. `Win+R` and typing `cmdk`, `cmd`, `console` or `terminal` also work.
- **Kid-safe by default.**
  - Hard blocks that no "yes" can override: formatting/partitioning drives, deleting Windows or a whole drive recursively, disabling Defender/security services, registry hacks on `HKLM`, download-and-execute (encoded PowerShell, `curl … | cmd`, `mshta http`, …), credential theft, changing admin accounts, fork bombs.
  - Confirmation prompts for deleting files, killing programs, shutting down, changing the registry/services/scheduled tasks/network/power settings, running arbitrary PowerShell, long system scans, and similar.
  - Confirmation is deterministic and separate from the AI, so a confused or prompt-injected model cannot skip it. Command output is clearly marked as untrusted data in the model's instructions.
  - `set` in a command is not persisted, compound `cd` is not persisted, and interactive commands that wait for typing are not supported.

## Install

### From a release (recommended)

1. Download `cmdkids-<version>-windows-x86_64.zip` from [Releases](../../releases) and extract it.
2. In PowerShell, from the extracted folder:

   ```powershell
   pwsh -File .\install.ps1
   ```

   No administrator rights are needed. The installer:
   - copies everything to `%LOCALAPPDATA%\Programs\Command Prompt (Kids)`;
   - creates `console.exe`, `terminal.exe` and `cmd.exe` hard links next to `cmdk.exe`;
   - creates Start Menu shortcuts named `Command Prompt (Kids)`, `cmdk`, `cmd`, `console`, `terminal`, and a desktop shortcut, all with the cmd.exe icon and **Run as administrator** enabled;
   - registers per-user App Paths for `cmdk.exe`, `cmd.exe`, `console.exe`, `terminal.exe`;
   - adds the install folder to your user `PATH` (skip with `-NoPathUpdate`).

3. Search Windows for `cmdk`, `cmd`, `console` or `terminal` (or `Command Prompt (Kids)`), or press `Win+R` and type one of them.

To remove it: `pwsh -File uninstall.ps1` (from the install folder or the extracted release). Add `-RemoveConfig` to also delete `%APPDATA%\cmdkids`.

Requirements: 64-bit Windows 10/11. `curl.exe` (included with Windows 10 1803+ and Windows 11) is used for HTTPS. No admin rights are required to run.

### First run

Launching in a terminal starts a short setup wizard:

1. **Free & keyless** — Pollinations `openai-fast`; no account, works immediately, a few seconds per AI request.
2. **OpenRouter free** — `openrouter/free`; needs a free key from <https://openrouter.ai/keys>, or `OPENROUTER_API_KEY` already set in your environment. Fast and recommended if you have a key.
3. **Auto-configure** — paste any OpenAI-compatible endpoint URL and optional key; a model reads `/models`, picks the model, and a live test verifies it.
4. **Raw commands only** — no AI; literal `cmd` commands and instant intents still work.
5. **Keep current settings** (shown when running `/setup` again).

Setup is optional to repeat later: use `/setup` or `/settings` anytime. A config file is written to `%APPDATA%\cmdkids\config.json` (override with `--config PATH` or `CMDKIDS_CONFIG`).

## Usage

Type a request at the prompt. `/help` lists everything.

| You type | What happens |
|---|---|
| `dir /a` | Runs literally in `cmd.exe` immediately (no AI). |
| `ls`, `pwd`, `clear`, `cat notes.txt`, `rm old.txt` | Local aliases → `dir`, `cd`, `cls`, `type`, `del`. |
| `list files` | Instant → `dir`. |
| `what's my ip?` | Instant → `ipconfig \| findstr /i "IPv4 IPv6"`. |
| `open notepad` | Instant → `start "" notepad`. |
| `go to desktop` | Instant → `cd /d "%USERPROFILE%\Desktop"` (persists in the session). |
| `make a folder called My Games` | Instant → `mkdir "My Games"`. |
| `show me the 5 largest files here` | AI → proposes a real `cmd` pipeline, runs it, shows output. |
| `delete all the tmp files here` | AI asks `Delete all .tmp files in this folder? y/n` with a proposed command, npm-style. `y` runs it immediately; `n` or Enter cancels. |
| `what did that error mean?` | AI answers using the real exit code and output from the previous command. |
| `format c:` | Blocked locally with an explanation; never executed. |
| `shutdown /s /t 0` | Deterministic safety check asks for confirmation first. |

### One-shot mode

```powershell
cmdk /c "list files"
cmdk --config C:\temp\kids.json /c "show me what is using space in this folder"
```

`/c` prints only the command output (no banner or timing markers) and returns the last command's exit code, so it can be scripted. If the AI responds with a question instead of a command, the question and its choices are printed and the process exits.

### Command-line options

```
cmdk                                 interactive prompt
cmdk /c "text"                       one-shot natural language or cmd command
cmdk --setup                         force the setup wizard (interactive terminals)
cmdk --settings                      open settings first
cmdk --config PATH                   config file to use (also CMDKIDS_CONFIG)
cmdk --model ID                      temporary model override
cmdk --api-base URL                  temporary endpoint (sets provider custom unless also --provider)
cmdk --api-key KEY                   temporary API key override
cmdk --provider NAME                 pollinations | openrouter | custom | none
cmdk --no-setup                      skip first-run setup (raw/instant, or configured AI)
cmdk --no-banner                     skip the startup banner (useful when launched from cmd.exe, whose header stays visible)
cmdk --verbose                       show status/timing lines and AI explanations
cmdk --version | --help
```

Temporary overrides are not saved unless you change them in `/settings` or use `/model`, `/key`, etc.

### In-app commands

| Command | Purpose |
|---|---|
| `/help` | Help and examples. |
| `/settings` | Menu: model, key, provider preset, auto-detect endpoint, fast-path toggle, safety toggle, timeout, verbosity, reset. |
| `/setup` | Run the setup wizard again. |
| `/model [id]` | Show or set the model id. |
| `/key [key\|clear]` | Show key status, set a saved key, or clear it (`OPENROUTER_API_KEY` still applies when set). |
| `/provider [pollinations\|openrouter\|custom\|off]` | Switch preset. |
| `/endpoint [url]` | Set a custom OpenAI-compatible base URL. |
| `/auto [url]` | Search the endpoint's `/models`, have a model pick and translate the config, verify it, and save on confirmation. |
| `/mode [fast\|ai]` | `fast` (default): raw commands and instant intents bypass AI. `ai`: everything except cmdk commands goes to AI. |
| `/timeout [secs]` | Command timeout, 5–300 s (default 30). |
| `/verbose [on\|off]` | Show status/timing lines (`fast:`, `ai 814ms:`, `confirmed:`), the `done` line and any model explanation. Off by default so output looks like plain cmd. |
| `/config` | Show settings, including where the key comes from. |
| `/reset` | Forget conversation, pending question and translation cache. |
| `/cls` | Clear the screen. |
| `exit` / `quit` | Leave. |

## Models, keys and endpoints

`/settings` and `/setup` share the same provider presets:

| Provider | Chat URL | Key | Notes |
|---|---|---|---|
| `pollinations` | `https://text.pollinations.ai/openai` | none | Model `openai-fast`. Keyless fallback; latency varies with the free service. |
| `openrouter` | `https://openrouter.ai/api/v1/chat/completions` | saved key or `OPENROUTER_API_KEY` | Default `openrouter/free`. Free models get `reasoning.effort = "none"` and throughput-sorted routing. |
| `custom` | `<api_base>/chat/completions` | optional `Authorization: Bearer <key>` | Any OpenAI-compatible `/models` + `/chat/completions` endpoint. Trailing `/` and `/chat/completions` are stripped from the base. |
| `none` | — | — | AI off. |

**Auto-detect** works like this:

1. Try `<url>/models`, `<url>/v1/models`, `<url>/openai/v1/models` until a list is returned (Bearer key if given; `OPENROUTER_API_KEY` for `openrouter.ai`).
2. If the list contains `:free` models or `openrouter/free`, restrict candidates to those (so a free-tier key never gets pointed at a paid model).
3. Ask a selector model to pick an id and explain the choice (OpenRouter itself when available, the current working provider, or Pollinations' keyless model). If no selector is reachable, a built-in heuristic picks a sensible free/fast chat model.
4. Send a tiny "Reply with the single word OK." request to the chosen model. Tool-only, rate-limited or broken models are skipped and the next candidate is tested (up to 5).
5. Show `provider`, `API base`, `model`, and why; save only after you confirm.

Example config (written by setup/settings):

```json
{
  "version": 1,
  "provider": "openrouter",
  "api_base": "https://openrouter.ai/api/v1",
  "model": "openrouter/free",
  "api_key": "",
  "key_env": "OPENROUTER_API_KEY",
  "direct_commands": true,
  "confirm_risky": true,
  "timeout_secs": 30,
  "max_context_chars": 6000,
  "max_tokens": 320,
  "max_history": 10,
  "verbose": false,
  "setup_done": true
}
```

If you paste a key into setup/settings it is stored as plain text in this file (user profile only). Prefer leaving it empty and setting `OPENROUTER_API_KEY` in your environment if you do not want it on disk. Keys are only sent to the endpoint for the active provider.

## How it works

```
         +----------------------------+
 input ->|  app commands (/...)       |
         +-------------+--------------+
                       |
         +-------------v--------------+     no pending question
         |  fast path (if enabled)    |-----------------------+
         |  instant intents, aliases, |                       |
         |  literal cmd detection     |                       |
         +-------------+--------------+                       |
                       | not matched / pending answer         |
         +-------------v--------------+                       |
         |  session cache (safe runs) |                       |
         +-------------+--------------+                       |
                       | miss                                 |
         +-------------v--------------+    HTTPS via curl.exe |
         |  model -> JSON action      |<----------------------+
         |  run | ask | reply | none  |
         +-------------+--------------+
                       |
     ask -> show question, save pending; y/n resolved locally when a command was proposed
     run -> risk check -> (block | confirm | execute) -> cmd.exe -> show output -> history
                                                                  |
                                                      "[cmd result] ..." next turn
```

- **Model protocol:** one JSON object with `action`, `confidence`, `command`, `question`, `choices`, `answer`. The parser tolerates code fences and surrounding prose by extracting the first JSON object. Replies that are not usable JSON produce a clear error and the failed turn is removed from history.
- **Confidence:** a `run` below confidence 0.65 is converted into a yes/no "Did you mean …?" check.
- **Pending questions:** while a question is pending, the next line is treated as its answer rather than as a new fast-path request. Yes/no asks with a proposed command and the right choices are resolved locally (`y` executes, `n` or Enter cancels) or sent to the model when more interpretation is needed.
- **Result feedback:** after every fast-path, cached, confirmed or AI-executed command, a synthetic `[cmd result]` message with command, exit code, directory and clipped output (5000 chars) is appended to history. History is trimmed by message count and characters before each request.
- **Risk checks:** `classify_risk()` returns `Safe`, `Confirm` or `Block`. `Confirm` is bypassed when the user just answered the AI's own yes/no question or the deterministic "Run it?" prompt for the same action; `Block` is never bypassed.
- **Transport:** `curl.exe` is invoked directly (no shell) with a temp request body, `--connect-timeout 10`, `--max-time` equal to the configured timeout, and `-w` to capture the HTTP status. This avoids depending on Blood's pre-alpha TLS stack. One immediate retry is made for curl/network errors, timeouts, HTTP 429 and 5xx.
- **`cd`:** a plain `cd`/`chdir` is resolved by a child `cmd.exe` and the resulting directory becomes the session's working directory. `cls` runs with inherited console handles so it clears the real screen. Everything else runs as `cmd.exe /d /s /c "<command>"` with captured stdout/stderr and a kill-on-timeout budget.
- **Session cache:** up to 64 safe `run` translations keyed by lowercased request; cleared with `/reset` or option 9 in settings.

## Build from source

Requirements:

- Blood 0.0.19 on Windows (this repo was built with the installed compiler at `%LOCALAPPDATA%\Programs\Blood\bin\blood.exe`).
- Clang/lld-link from LLVM or Visual Studio Build Tools with the MSVC toolchain (see Blood's [Windows guide](https://github.com/anomalyco/blood/blob/HEAD/docs/windows-bootstrap.md)); `scripts/build.ps1` adds the usual locations to `PATH`.
- PowerShell 7 (or Windows PowerShell 5.1 for the scripts).

```powershell
pwsh -File .\scripts\build.ps1      # blood check, blood test, blood build -> cmdk.exe
pwsh -File .\scripts\package.ps1    # dist\cmdkids-0.1.0-windows-x86_64.zip + SHA256SUMS.txt
```

Or directly:

```powershell
blood test
blood build cmdkids.main -o cmdk.exe
```

### Tests

- `blood test` — 21 unit tests for config round-trips and URL normalization, JSON escaping/parsing, model action parsing, history trimming, prompt body construction, raw-command detection, aliases, instant intents, risk classification, and output context.
- `pwsh -File .\tests\smoke.ps1` — 11 end-to-end tests driving the built `cmdk.exe` against a local mock OpenAI-compatible endpoint (`tests/mock-openai.js`, requires Node.js): version, raw fast path, instant intent, persistent `cd`, hard block, custom endpoint translation, custom endpoint in a piped session, AI ask → `y` executes, AI ask → `n` cancels, auto-detect saving a translated config, instant parent navigation.

### Project layout

```
main.blood            REPL, CLI, setup wizard, settings, conversation flow, rendering
src/config.blood      Config, providers, presets, config JSON IO, URL helpers
src/brain.blood       prompts, request building, curl transport, parsing, history, discovery, tests
src/runner.blood      risk classifier, raw/alias/instant resolution, cmd.exe execution, tests
src/textutil.blood    string/JSON helpers and tests
install.ps1           per-user installer (Start Menu, App Paths, PATH, aliases)
uninstall.ps1         removes shortcuts, registry keys, PATH entry and files
scripts/              build, package, release helpers
tests/                Node mock endpoint and PowerShell smoke suite
```

## Limitations and notes

- Windows x86-64 only. It shells out to `cmd.exe` and `curl.exe`.
- Interactive console programs that wait for typing (`pause`, `set /p`, `choice`, `diskpart`, editors, `more` without a pipe, installers) are not supported because child stdin is null. GUI apps are opened with `start "" <app>`.
- Direct `cd` persists. `set`/`setx` changes are not kept between commands (`setx` is confirmed first), and `cd` inside `a && cd b` only affects that command line.
- The risk classifier is pattern-based. It blocks the obvious catastrophic and download-and-execute cases and confirms other high-impact commands, but it is not a security sandbox. Turn on `/verbose on` if you want to see each translated command line before answering `y`.
- Free model endpoints are best-effort and can be slow or rate-limited. Pollinations has no SLA; OpenRouter's free router and free models vary. Use `/settings` to switch models or point at your own endpoint.
- `confidence` is self-reported by the model; the app pairs it with deterministic checks.
- Blood is pre-alpha. Building requires the pinned Blood 0.0.19 toolchain; newer compiler releases may need small syntax updates.
- Saving an API key stores it as plain text in `%APPDATA%\cmdkids\config.json`. Environment variables are not written to disk.

## License

MIT © 2026 ruletz. See [LICENSE](LICENSE). Third-party notes are in [THIRD-PARTY-NOTICES.txt](THIRD-PARTY-NOTICES.txt).
