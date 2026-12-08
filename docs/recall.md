# Recall: what the private notes already say

The code map (`graphify`) reads code only. `brain/` is left out of it, so a
topic raised again weeks later would not bring back what was written about it.

```
just recall dark mode
```

## What it reads

The `.md` and `.txt` notes under `brain/`. Never anything under a `secrets/`
folder, nor `05-files/`, `logs/`, the templates, hidden folders or links to files.

## How it matches

- Any of the words, anywhere inside a word, in any case.
- Turkish letters are folded both ways: `gorunum` finds `görünüm`, and back.
- Lines holding more of the words come first, then the newest file name.

## What it prints

At most 30 lines as `file:line  text`, shared between the groups so a long
journal does not push the rest out:

| Group | Files |
|---|---|
| Journal, newest first | `brain/01-journal/` |
| Research | `brain/02-research/`, each line with the note's `status:` |
| Owner notes | a file named like `owner-notes` (or `sahip-notlari`), anywhere in `brain/` |
| Standing decisions | a file named like `standing-decisions`, `working-agreement` (or `calisma-duzeni`) |
| Other notes | the rest |

It uses ripgrep when installed and `grep` otherwise.

## Optional: run it on every message (Claude Code)

Off by default. To turn it on, add this group under `hooks` in the project's
`.claude/settings.json` (or `.claude/settings.local.json` for this machine only):

```json
"UserPromptSubmit": [
  {
    "hooks": [
      {
        "type": "command",
        "command": "cd \"$CLAUDE_PROJECT_DIR\" && just _recall-hook 2>/dev/null || true",
        "timeout": 2
      }
    ]
  }
]
```

The hook takes up to six of the message's longer words (five letters or more)
and adds the top eight lines to the session's context. It gives up after 0.8
seconds (so when many thousands of lines match, it adds nothing), says nothing when anything goes wrong, and never blocks the message.
Removing the group turns it off. It needs `perl` with `JSON::PP`, which macOS
and ordinary Linux installs have. Claude Code then sees those note lines with
every message, so leave it off where that is not wanted.

## The code map stays fresh

After a `just save`, a `just delegate-accept` or a fleet accept that changed
more than documents, a repository that already has a map gets it redrawn in the
background, one run at a time per repository. Without `graphify` nothing
happens. `AI_BACKBONE_NO_MAP=1` turns it off.
