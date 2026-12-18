# Two Claude desktop apps, two accounts, both with Remote Control (macOS)

Your normal **Claude.app** stays account #1. This script makes a second app,
**Claude (work)**, that runs next to it, signed in to account #2, with its own
Remote Control.

## Setup (one time)

```bash
cd tools/claude-multi-account
./claude-profile.sh create work        # any name: work, personal, acct2…
```

This creates `~/Applications/Claude (work).app`.

1. **Quit the normal Claude app** (⌘Q). This matters for sign-in only: the browser
   sends the login back to whichever Claude is running.
2. Open **Claude (work)** (Spotlight → "Claude (work)") and sign in with your
   **second** account.
3. Turn on **Remote Control** in its settings.
4. Run `./claude-profile.sh create main` and open **Claude (main)** for your
   first account. Both now run at the same time, each with its own account and
   its own Remote Control.

   Why not the regular Claude icon? While Claude (work) is open, macOS thinks
   "Claude" is already running, so the regular icon only brings the work window
   to the front. Claude (main) opens your normal account as its own copy.

From then on, just open both apps whenever you like. You only repeat step 1 if
you ever need to sign in again to the second app.

## How it works

`Claude (work).app` is a wrapper that starts the real `/Applications/Claude.app` with:

| Setting | What it separates |
|---|---|
| `--user-data-dir=~/Library/Application Support/Claude-Profiles/work/app-data` | Login, settings, chats cache, and the "only one window" lock, so a second copy can open |
| `CLAUDE_CONFIG_DIR=…/Claude-Profiles/work/claude-config` | Claude Code's config and keychain login, so Remote Control registers under account #2 instead of fighting with account #1 |

Nothing is copied or patched; Claude updates keep working for both apps.

## Other commands

```bash
./claude-profile.sh list                 # profiles you have
./claude-profile.sh remove work          # delete the app, keep its data
./claude-profile.sh remove work --purge  # delete the app and its data
```

## Bonus: the CLI with the second account

```bash
alias claude-work='CLAUDE_CONFIG_DIR="$HOME/Library/Application Support/Claude-Profiles/work/claude-config" claude'
```

Add that to `~/.zshrc`; `claude-work` then uses the same account as the Claude (work) app.

## Troubleshooting

- **"Claude desktop not found"**: if Claude isn't in `/Applications`, run
  `CLAUDE_APP="/path/to/Claude.app" ./claude-profile.sh create work`.
- **macOS says the app can't be opened**: right-click it → Open, once.
- **The regular Claude icon won't open while Claude (work) runs**: use
  Claude (main) instead (step 4), or run `env -u CLAUDE_CONFIG_DIR open -n -a Claude` in Terminal.
- **Normal Claude says "Couldn't find this session's messages"**: it was started
  from inside a profile (for example by Claude Code running in Claude (work)) and
  picked up that profile's folder. Quit it and open it with Claude (main) or the
  `env -u` command above.
- **The second app opened your first account**: you signed in while the normal
  Claude was running. Quit both, open only Claude (work), sign out and in again.
