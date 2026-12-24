# terminal

My terminal environment: zsh with `.zshrc`, `.zshenv`, the themes, the "newterm" login banner and my [`scripts`](https://github.com/seanhelling/scripts). It's installed from git checkouts and kept current with `termupdate` and `shellupdate`. **Linux only** (tested on Ubuntu 26.04).

## Install

On a fresh machine, as a normal user with sudo, in the stock `bash`:

```bash
curl -fsSL https://raw.githubusercontent.com/seanhelling/terminal/main/install.sh | bash
```

That one line:

1. Clones this repo to `~/.local/share/terminal`. Override with `TERMINAL_HOME`.
2. Runs `prep.sh`. It asks for your sudo password (once, if sudo needs one), installs packages with `apt-get`, makes zsh your login shell, and installs oh-my-zsh with its plugins. If prep can't finish, it warns and the install carries on.
3. Runs `termupdate`, which installs `~/.newterm`, the theme, `~/.zshrc` and `~/.zshenv`, each backed up to `~/.zsh-backup/` first. On a new machine you get the `sfx` banner, the powerlevel10k theme and cyan. Re-running the installer keeps whatever you've chosen since.
4. Installs the [`scripts`](https://github.com/seanhelling/scripts) package and the tools they use, linked into `~/.bin`.
5. Starts zsh in your terminal, showing the banner and prompt. Every later login is zsh.

Typing `exit` in that first zsh returns you once to the bash you started from.

| Option (after `bash -s --`) | Effect |
|---|---|
| `--no-scripts` | Don't install the scripts package. |
| `--no-deps` | Skip prep (no packages, no login-shell change, no oh-my-zsh) and the scripts' tools. |
| `--branch B` | Install this repo from branch `B` instead of `main`. |
| `--scripts-branch B` | Install the scripts from branch `B` instead of `main`. |

For example: `curl -fsSL …/install.sh | bash -s -- --no-scripts`.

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
| `-n <profile>` | Login banner. One of `sfx`, `sfxl`, `core`, `aws`, `awsl`, `hetzner`, `do`, `sean`, `mc`, `megan`, `test` or `none`, plus the aliases `staticflux`, `sfxlow`, `mimocad`, `mh` and `basic`. The old `new/<profile>` form still works. Terminals narrower than 65 columns show no banner. |
| `-t <theme>` | `p10k` (the default; `default` is the same), `seanfive`, `low` (seanfour-low), or any theme in `terminal/themes`. |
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
