# terminal

My zsh setup: `.zshrc`, `.zshenv`, the themes, and the "newterm" login banner. It's installed from a git checkout and kept current with `termupdate`. **Linux only.**

> **Status:** not published yet. The GitHub repo `seanhelling/terminal` doesn't exist yet, so the install command below won't work until it does. Machines set up with the old `api.seanhelling.com` installer are not migrated yet; they keep using the API until the migration step.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/seanhelling/terminal/main/install.sh | bash
```

This:

1. Clones the repo to `~/.local/share/terminal`. Override with `TERMINAL_HOME`.
2. Runs `prep.sh`: installs packages with `apt-get` where it can, makes zsh the login shell, and installs oh-my-zsh. If prep can't finish (for example, no sudo), it warns and the install carries on. Skip this step with `--no-deps`.
3. Runs `termupdate`, which installs `~/.newterm`, the theme, `~/.zshrc` and `~/.zshenv`. Each one is backed up to `~/.zsh-backup/` first. On a new machine you get the `sfx` banner and the `seanfive` theme. Re-running the installer keeps whatever you've chosen since.

It doesn't install the [`scripts`](https://github.com/seanhelling/scripts) package. That has its own installer:

```bash
curl -fsSL https://raw.githubusercontent.com/seanhelling/scripts/main/install.sh | bash
```

`~/.zshenv` puts `~/.bin` on `PATH`, and `.zshrc` uses `colorslib` from it when it's there.

## Update and change settings

```bash
termupdate                 # pull and reinstall, keeping your current choices
termupdate -n aws -c aws   # switch banner and host colour
termupdate -t p10k         # switch to powerlevel10k
termupdate -V              # show the installed version and whether you're behind
termupdate -r otherhost    # run termupdate on another machine over ssh
```

`termupdate` pulls the checkout first. If that fails, nothing on disk changes. It checks every choice before touching any file, so a typo in a profile name changes nothing either.

`~/.zshrc` starts with a short per-machine header (colour, theme, banner, install path, timestamps), followed by the contents of `terminal/zshrc`. Use `-z debug` to turn on the zshrc's debug output.

| Option | Effect |
|---|---|
| `-n <profile>` | Login banner. One of `sfx`, `sfxl`, `core`, `aws`, `awsl`, `hetzner`, `do`, `sean`, `mc`, `megan`, `test` or `none`, plus the aliases `staticflux`, `sfxlow`, `mimocad`, `mh` and `basic`. The old `new/<profile>` form still works. |
| `-t <theme>` | `default` (seanfive), `low` (seanfour-low), `p10k`, or any theme in `terminal/themes`. |
| `-c <colour>` | Host colour: a 256-colour number, or `aws`, `sean`, `purple`, `hetzner`, `core` or `do`. |
| `-z standard` or `-z debug` | The zshrc variant. |
| `-o` | Install the p10k override. |
| `-p` | Update powerlevel10k from git. |
| `-q`, `-v` | Quiet or verbose output. |
| `-f` | Allow running as root. |

## Editing

- **zshrc, zshenv and themes** are plain files under `terminal/`. Edit, commit and push, then run `termupdate` on each machine.
  - If you change `terminal/zshrc`, update `tests/golden/zshrc.expected-diff`. It records every intentional difference from the file the old API served:
    ```bash
    diff tests/golden/zshrc-standard terminal/zshrc | grep '^[<>]' > tests/golden/zshrc.expected-diff
    ```
- **Banners** are generated. Don't edit `terminal/newterm/*.zsh` directly.
  - The sources live in `terminal/newterm/src/`:
    - `template.zsh` is the banner script.
    - `profiles/<name>.conf` sets the colours, the art and whether to show system details.
    - `profiles/<name>.art` holds the art.
    - The region banners (`core`, `aws`, …) are built from `ZONE`, `ZONE_COLOR` and `BOTTOM` in their `.conf`.
  - After editing, regenerate:
    ```bash
    tools/render-newterm
    ```
  - The generated files currently match what the old API served, byte for byte, including a few known quirks that will be fixed separately:
    - `mc` has empty art.
    - The non-detail profiles render `|| -eq 0`.
  - The golden tests check this match. When you change a banner on purpose, update its file in `tests/golden/newterm/` in the same commit.

## Development

```bash
bash tests/run                    # all tests
bash tests/run tests/test_termupdate.sh
tools/render-newterm --check      # are the banners up to date?
```

The tests run in a throwaway `HOME`, and never touch yours or use the network. They also run on macOS, for local development. CI runs them on Ubuntu, along with `shellcheck`, `zsh -n` and the banner check.
