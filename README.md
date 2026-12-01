# claude-code-router-hooks

Claude Code hooks for PowerShell: route heavy prompts to a stronger model and get a warning before your context window fills up.

![License: MIT](https://img.shields.io/badge/license-MIT-green) ![Platform: Windows](https://img.shields.io/badge/platform-Windows-blue) ![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE) ![Claude Code](https://img.shields.io/badge/Claude%20Code-UserPromptSubmit%20hooks-orange)

Two small `UserPromptSubmit` hook scripts for Claude Code. They add one line of text to your prompt context, and Claude acts on it.

- `route.ps1` marks heavy prompts so a cheaper main model hands the hard part to a stronger model through a subagent call.
- `context-watch.ps1` reads the session transcript, and once the context passes a threshold (default 150,000 tokens) it tells Claude to finish the current task and write a handoff for a fresh session.

## Features

- Keyword and length based routing for prompts, with your own keyword list.
- `!opus` forces the strong model for one prompt, `!sonnet` keeps it on the main model.
- Context size read from the last `usage` entry in the transcript (input plus cache read plus cache creation tokens).
- `!handoff` triggers the handoff message on demand.
- Settings in one optional JSON file. No dependencies.

## Requirements

- Windows with PowerShell 5.1 or newer
- Claude Code with hooks support

## Install

1. Copy `route.ps1` and `context-watch.ps1` to a folder, for example `%USERPROFILE%\.claude\hooks\`.
2. Optional: copy `hooks.config.example.json` to `hooks.config.json` in the same folder and edit it.
3. Register both in your Claude Code `settings.json`:

```json
{
  "hooks": {
    "UserPromptSubmit": [
      {
        "hooks": [
          { "type": "command", "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"%USERPROFILE%\\.claude\\hooks\\route.ps1\"" },
          { "type": "command", "command": "powershell -NoProfile -ExecutionPolicy Bypass -File \"%USERPROFILE%\\.claude\\hooks\\context-watch.ps1\"" }
        ]
      }
    ]
  }
}
```

## Usage

Type prompts as usual. When a prompt contains a heavy keyword or is longer than `min_prompt_length`, Claude sees a `ROUTER:` line telling it to do lookups itself and delegate the judgement part to one subagent call with the strong model. When the context is large, Claude sees a `CONTEXT:` line telling it not to start a big task and to prepare a handoff.

The hooks only inject text. The handoff itself depends on instructions in your own `CLAUDE.md`, for example a rule that describes what a handoff prompt should contain. The messages refer to that rule.

## Configuration

`hooks.config.json` (all keys optional):

| Key | Default | Meaning |
|---|---|---|
| `router.heavy_keywords` | audit, strategy, architecture, ... | Words that mark a prompt as heavy. Plain words match as whole words, non-ASCII entries match as substrings. |
| `router.min_prompt_length` | 600 | Prompts longer than this count as heavy. |
| `router.strong_model` | opus | Model name Claude is told to pass to the subagent. |
| `context_watch.warn_tokens` | 150000 | Context size that triggers the warning. |

## How it works

Both scripts read the hook JSON from stdin (`prompt`, `transcript_path`) and print a line to stdout, which Claude Code adds to the context. `context-watch.ps1` scans the last 400 transcript lines backwards for the newest `usage` block. If nothing matches or anything fails, the script exits silently.

## FAQ

**The hooks do nothing.** Run `echo {"prompt":"audit the budget"} | powershell -File route.ps1`. If it prints a `ROUTER:` line, the problem is the `settings.json` registration or the path.

**The token count looks low.** The count comes from the newest assistant message in the transcript, so it is the size of the last request, not a running total.

**Can I use it on macOS or Linux?** Not as is. The scripts are PowerShell 5.1 style, though they should run under `pwsh` with small changes.

## Contributing

Issues and pull requests are welcome. Keep the scripts dependency free.

## License

MIT, see `LICENSE`.

## Credits

Built for [Claude Code](https://docs.claude.com/en/docs/claude-code) hooks.
