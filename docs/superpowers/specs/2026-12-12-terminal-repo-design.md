# `terminal`: standalone terminal setup, design

**Date:** 2026-12-12 · **Status:** approved (split from the combined `/sh` design; no migration, no prod changes)

## Why

The terminal setup served under `api.seanhelling.com/sh/terminal` is edited live on the server and rendered by PHP. It covers:

- `zshrc` and `zshenv`
- the zsh themes
- the newterm login banners
- `termupdate` and `prep`

Sean wants to install and maintain it **apart from the script package**. Scripts live in the sibling repo `scripts`. Machines should pull the terminal setup from GitHub with git, not from the API.

## Goals for this milestone

- A local repo `terminal` with every terminal payload.
- Machines install and update with git: clone once, then `termupdate` pulls. No mtime version checks.
- PHP templates replaced by plain files, plus a PHP-free banner generator.
- Tests proving the output matches what is served today where it should.

## Non-goals

- **Migrating existing machines,** and any API shims.
- **Any change on `internal`.**
- **Creating or pushing `seanhelling/terminal` on GitHub.**
- **Installing the scripts.** Today's installer chains into the scripts install. The new one does not; each README shows both one-liners.
- **v1 newterm (`newterm.php`).** Its outputs are kept in `../snapshot/rendered/newterm-v1/`.

## Anti-goals

The milestone fails, even if it works, if it does any of these:

- touches the real `$HOME` in tests;
- needs PHP or the API to install or update;
- silently changes banner bytes or zshrc contents.

## Approaches considered

- **A. A git checkout on each machine, updated with `pull` (chosen).**
- **B. Per-file downloads from `raw.githubusercontent.com` plus a CI manifest.** Rejected, as in the scripts design.
- **C. Release tarballs.** Rejected, as in the scripts design.

## Design

### Repo layout

```
install.sh                 clone/pull, prep (deps, chsh, oh-my-zsh), termupdate
terminal/termupdate.sh     ported: installs from the checkout instead of URLs
terminal/prep.sh           imported unchanged
terminal/zshrc             plain zsh, converted from zshrc.php
terminal/zshenv            termupdate() points at the checkout; still adds ~/.bin to PATH
terminal/themes/           imported byte-for-byte
terminal/newterm/<p>.zsh   generated banners (17 v2 profiles), committed
terminal/newterm/src/      template + per-profile data
tools/render-newterm       generator (bash, no PHP); --check for CI
tests/                     plain bash harness
.github/workflows/ci.yml
README.md
```

### Decisions

1. **Fresh history.** Commit 1 is the byte-exact server state of the terminal files.
2. **Names and locations.**
   - The checkout lives at `TERMINAL_HOME=${TERMINAL_HOME:-$HOME/.local/share/terminal}`.
   - The source is `TERMINAL_REPO=${TERMINAL_REPO:-https://github.com/seanhelling/terminal.git}`.
   - `TERMINAL_NO_PULL=1` skips the pull, for tests.
3. **Relationship to `scripts`.**
   - `zshenv` keeps adding `~/.bin` to `PATH`.
   - `zshrc` keeps sourcing `~/.bin/colorslib` only if it exists.
   - Nothing else connects the two. The terminal repo owns the zsh startup files, and the scripts repo never writes them.
4. **zshrc**
   - A plain file. `DEBUG=false` by default, and `TERMDEBUG=true` enables it. The `debug` variant becomes a header flag.
   - `DS_UPDATE` and `DS_FILE` move into the per-machine header.
   - The embedded `termupdate` and `-V` use the checkout and `git fetch`.
5. **termupdate**
   - Same options as today, the same per-machine header (`ZSHCOLOR`, `ZSH_THEME`, `NEWTERM`), and the same backups.
   - Files are copied from the checkout.
   - It accepts the legacy `new/<profile>` names.
   - No GNU-only flags.
   - `-r host` runs the remote machine's installed checkout.
6. **newterm**
   - Generated files must equal the live API's output byte for byte, quirks included. The quirks get fixed later in separate commits.
   - **Builder latitude:** a profile that is impractical to generate faithfully may be kept as a verbatim file. Each such profile is listed in the commit.
7. **Tests** use an isolated `HOME` with a space in its path, a local origin, and no network.

### Amendment (2026-12-12)

The terminal setup is **Linux-only**, by Sean's decision. The installer and `termupdate` need not support macOS, and CI runs on Ubuntu only. The tests still run on macOS for local development.

## Deferred to the migration milestone

- API shims for `/sh/terminal/*` and self-migration of installed machines.
- v1 newterm profiles.
- `terminal/themes/seanfive.zsh-theme` still refers to `/sh/t/theme/seanfive`. It is imported unchanged.
- Archiving the old public `seanhelling/dotfiles` repo (2019), which is an earlier version of this setup.
