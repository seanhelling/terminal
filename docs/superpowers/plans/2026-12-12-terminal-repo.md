# `terminal` repo (milestone 1) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build, locally, the `terminal` repo. It holds the zsh setup (zshrc, zshenv, themes, newterm banners, termupdate, prep), installs with `git clone`, and updates with `termupdate`, with no PHP and no API.

**Architecture:**
- Import the files byte-for-byte.
- Replace the PHP banner generator with a bash renderer, pinned by golden files captured from the live API.
- Turn the zshrc template into a plain file guarded by an expected-diff file.
- Port termupdate to copy from the local checkout.

**Tech Stack:** bash (portable to macOS `/bin/bash` 3.2), zsh 5.x, git, shellcheck. Tests use a plain bash harness.

**Spec:** `docs/superpowers/specs/2026-12-12-terminal-repo-design.md`

**Paths used below:**
- `REPO=/Users/sean/claude/20261212-seanhelling-api-refactor/terminal`
- `SNAP=/Users/sean/claude/20261212-seanhelling-api-refactor/snapshot`. This is read-only.

## Global Constraints

- **No changes on host `internal`.** Do not create, push or delete any GitHub repo, and do not add a git remote.
- **No migration code,** and no API shims.
- **Do not install the scripts.**
- **Tests never touch the real `$HOME`** and never use the network.
- **Defaults:**
  - `TERMINAL_HOME` defaults to `$HOME/.local/share/terminal`.
  - `TERMINAL_REPO` defaults to `https://github.com/seanhelling/terminal.git`.
  - `TERMINAL_NO_PULL=1` skips the pull.
- **Portability.** New and ported bash code runs on macOS `/bin/bash` 3.2 and Linux. Do not use:
  - `mapfile` or `readarray`
  - `declare -A`
  - `${var,,}`
  - `grep -P`
  - `readlink -f` or `realpath`
  - `mkdir --parents`
  - GNU `getopt`
- **Leave the themes alone.** `terminal/themes/*` and `terminal/prep.sh` stay byte-identical to the snapshot.
- **Commit message trailer:** `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`

## Review Focus

These are the cases most likely to bite. Each has a test in the task that owns the code.

1. **Stock macOS bash 3.2 and BSD userland.** Task 5 adds `test_portability.sh`, and CI runs `/bin/bash tests/run` on macOS.
2. **Spaces in `$HOME` and `$TERMINAL_HOME`.** Every sandbox path contains a space (Task 1).
3. **Re-running termupdate.** The header must not stack, and `ZSHCOLOR` must be preserved without `-c`. Task 4, `test_rerun_preserves_color_no_stacking`.
4. **Unknown or legacy profile names.** `new/sfx` equals `sfx`, `nosuch` fails without touching `~/.newterm`, and `none` installs the no-op banner. Task 4.
5. **termupdate when the pull fails.** It returns non-zero, prints `update failed`, and leaves `~/.zshrc` unchanged. Task 4, `test_pull_failure_changes_nothing`.

---

### Task 1: Byte-exact import and test harness

**Files:**
- Create:
  - `terminal/termupdate.sh`, `terminal/prep.sh`, `terminal/zshenv` (`cp -p` from `$SNAP/server/terminal/`).
  - `terminal/themes/*`: all 8 files, including `.p10k.zsh` and `p10k-override`.
  - `legacy/terminal/zshrc.php`, `legacy/terminal/newterm2.php`, `legacy/terminal/install.sh`: deleted by the tasks that replace them.
  - `tests/golden/newterm/<17 files>`: from `$SNAP/rendered/newterm-v2/`.
  - `tests/golden/zshrc-standard`: from `$SNAP/rendered/zshrc-standard`.
  - `tests/run`, `tests/lib.sh`, `tests/test_harness.sh`
- **Not imported:** `newterm.php` (v1) and `tailscale-ssl-systemd.sh`.

**Interfaces (produced):**
- `tests/run` and `tests/lib.sh` are the same as in the `scripts` plan, Task 1, with `TERMINAL_*` in place of `SCRIPTS_*`:
  - `sandbox` exports `HOME="$SANDBOX/home dir"` and `TERMINAL_HOME="$HOME/.local/share/terminal"`, unsets `TERMINAL_NO_PULL`, and runs `exit 99` if the new `HOME` equals the real one.
  - `make_origin` exports `TERMINAL_REPO="$SANDBOX/origin"`, built from the working tree.
  - Also provided: `origin_commit`, `REPO_ROOT`, and the assertions `assert_eq`, `assert_file`, `assert_no_file`, `assert_same_bytes`, `assert_contains`, `assert_not_contains` and `assert_count`.

- [ ] **Step 1: Write `tests/test_harness.sh`** with the same three tests as the `scripts` plan.
- [ ] **Step 2: Run it.** Expected: FAIL.
- [ ] **Step 3: Implement `tests/run` and `tests/lib.sh`.**
- [ ] **Step 4: Run it again.** Expected: 3 PASS.
- [ ] **Step 5: Copy the payloads into place.**
- [ ] **Step 6: Verify the import.** Run:
  ```bash
  diff -r "$SNAP/server/terminal/themes" terminal/themes
  diff -r "$SNAP/rendered/newterm-v2" tests/golden/newterm
  cmp "$SNAP/server/terminal/prep.sh" terminal/prep.sh
  ```
  Expected: no output.
- [ ] **Step 7: Commit** in two commits:
  1. `import: terminal setup as served by api.seanhelling.com on 2026-12-12`
  2. `test: add bash test harness`

---

### Task 2: PHP-free newterm generator

**Files:**
- Create:
  - `tools/render-newterm`
  - `terminal/newterm/src/template.zsh`, plus partials if needed
  - `terminal/newterm/src/profiles/<name>.conf` and `.art`
  - `terminal/newterm/<name>.zsh`: 17 files
  - `tests/test_newterm.sh`
- Delete: `legacy/terminal/newterm2.php`

**Interfaces (produced):**
- `tools/render-newterm [--check] [--out DIR]` renders every profile in `terminal/newterm/src/profiles/` to `DIR/<name>.zsh`. `DIR` defaults to `terminal/newterm`. `--check` renders to a temp dir, compares, prints each stale or missing file, and exits 1 if there are any.
- **Profiles (17):** `sfx`, `staticflux`, `sfxl`, `sfxlow`, `core`, `aws`, `awsl`, `hetzner`, `do`, `sean`, `mc`, `mimocad`, `megan`, `mh`, `test`, `basic`, `none`.
- **Profile format:**
  - The `.conf` file is bash-sourceable `KEY=value` lines. The builder picks the keys, deriving them from what `newterm2.php` sets per profile: `$HAS_COMPLEXITY`, `$asciiArtColor`, `$textBase`, `$highlight`, and the header.
  - The `.art` file holds the header art verbatim.
  - Aliases may share art. `none` has no art.

- [ ] **Step 1: Write `tests/test_newterm.sh`.**
  - `test_<profile>_matches_golden`, one per profile: `assert_same_bytes tests/golden/newterm/<p> terminal/newterm/<p>.zsh`.
  - `test_render_check_clean`: `tools/render-newterm --check` exits 0.
  - `test_render_check_detects_stale`: in a temp copy, append a byte to `sfx.zsh`. `--check` then exits 1 and prints `sfx.zsh`.
  - `test_generated_profiles_parse`: `zsh -n` succeeds on each generated file.
- [ ] **Step 2: Run it.** Expected: FAIL.
- [ ] **Step 3: Implement the generator** by reverse-engineering `legacy/terminal/newterm2.php`.
  - Reproduce `escapeWhole` and `escapeLine` exactly.
  - Bake the FIGlet output for `mc`/`mimocad` into its `.art` file; do not call `figlet` at render time.
  - Keep the quirks, such as the empty interpolation in `-lt 86400 ||  -eq 0`.
  - **Fallback:** keep a profile as `src/profiles/<name>.verbatim`, emitted unchanged, and list each such profile in the commit message.
- [ ] **Step 4: Render and run the tests.** Run `tools/render-newterm && bash tests/run tests/test_newterm.sh`. Expected: all PASS.
- [ ] **Step 5: Delete `legacy/terminal/newterm2.php` and commit:** `newterm: replace PHP generator with bash renderer (byte-identical output)`.

---

### Task 3: Plain zshrc

**Files:**
- Create: `terminal/zshrc`, `tests/golden/zshrc.expected-diff`, `tests/test_zshrc.sh`
- Delete: `legacy/terminal/zshrc.php`

**Interfaces (produced):**
- `terminal/zshrc` is plain zsh: `tests/golden/zshrc-standard` with the two `export DS_*` lines removed.
- `tests/golden/zshrc.expected-diff` holds the exact output of `diff tests/golden/zshrc-standard terminal/zshrc | grep '^[<>]'`. **Any change to `terminal/zshrc` updates this file in the same commit.**

- [ ] **Step 1: Write `tests/test_zshrc.sh`.**
  - `test_parses`: `zsh -n terminal/zshrc`.
  - `test_no_php`: no `<?php`, and no unrendered `{$`.
  - `test_diff_is_expected`: the live diff equals the expected-diff file.
  - `test_debug_off_by_default`: the file contains `DEBUG=false` and `TERMDEBUG == true`.
- [ ] **Step 2: Run it.** Expected: FAIL.
- [ ] **Step 3: Create `terminal/zshrc` and the expected-diff file.**
- [ ] **Step 4: Run it again.** Expected: 4 PASS.
- [ ] **Step 5: Delete `legacy/terminal/zshrc.php` and commit:** `zshrc: replace PHP template with plain file`.

---

### Task 4: termupdate, zshenv and zshrc install from the checkout

**Files:**
- Modify: `terminal/termupdate.sh`, `terminal/zshenv`, `terminal/zshrc` (the embedded `termupdate` function and `-V`), `tests/golden/zshrc.expected-diff`
- Create: `tests/test_termupdate.sh`, `tests/api-allowlist.txt`

**Interfaces:**
- `source "$TERMINAL_HOME/terminal/termupdate.sh" [options]` runs in zsh with `return`, not `exit`.
  - Options as today: `-c color`, `-n newterm`, `-t theme`, `-z variant`, `-r host`, `-f`, `-o`, `-p`, `-v`, `-q`, `-h`.
  - **Pull first:** unless `TERMINAL_NO_PULL=1`, run `git -C "$TERMINAL_HOME" pull --ff-only -q`. On failure, print `update failed: …`, return 1, and change nothing.
  - It then installs:

    | File | Source |
    |---|---|
    | `~/.newterm` | `terminal/newterm/<name>.zsh`. A leading `new/` is stripped, the default is `sfx`, and an unknown name returns 1 without touching `~/.newterm`. |
    | `~/.oh-my-zsh/themes/<file>` | Aliases: empty or `default` → `seanfive`; `low`, `lw` or `lightweight` → `seanfour-low`. |
    | `~/.p10k.zsh` | Used when the theme is `p10k` or `powerlevel10k`; then `ZSH_THEME="powerlevel10k/powerlevel10k"`. |
    | `~/.p10k-override` | Installed with `-o`, or when the file already exists. |
    | `~/.zshrc` | The header (below) plus `terminal/zshrc`. |
    | `~/.zshenv` | `terminal/zshenv`. |

  - **Header**, one per line, in this order:
    ```
    export ZSHCOLOR="…"
    export ZSH_THEME="…"
    export NEWTERM="…"
    export TERMINAL_HOME="…"
    export DS_UPDATE="YYYYmmdd-HHMMSS"
    export DS_FILE="<last commit date of terminal/zshrc as YYYYmmdd-HHMMSS>"
    ```
    With `-z debug`, a final line `export TERMDEBUG=true` is added.
  - **Color:** `-c` wins. Otherwise the existing `~/.zshrc` `ZSHCOLOR` line is kept. Otherwise the default is `cyan`.
  - Backups go to `~/.zsh-backup/`.
  - It clones powerlevel10k only if `${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}/themes/powerlevel10k` is missing. Tests pre-create it.
  - `exec zsh` happens only when the shell is interactive.
  - `-r host` runs `ssh -o ConnectTimeout=2 host 'zsh -c "source \"\${TERMINAL_HOME:-\$HOME/.local/share/terminal}/terminal/termupdate.sh\" <args>"'`, and fails clearly if the remote has no checkout.
- `terminal/zshenv`:
  - `PATH=$PATH:$HOME/.bin` stays.
  - `termupdate()` becomes `source "${TERMINAL_HOME:-$HOME/.local/share/terminal}/terminal/termupdate.sh" "$@"`.
- `terminal/zshrc`:
  - The embedded `termupdate -V` runs `git -C "$TERMINAL_HOME" fetch -q`, then prints the short hash and date of the installed commit and either `up to date` or `N commits behind`.
  - Otherwise `termupdate` sources `termupdate.sh`.
  - No `api.seanhelling.com` anywhere.

- [ ] **Step 1: Write `tests/test_termupdate.sh`.** Each test sets up with `sandbox`, `make_origin`, a clone into `$TERMINAL_HOME`, `mkdir -p "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"` and `TERMINAL_NO_PULL=1`, then runs `zsh -c 'source "$TERMINAL_HOME/terminal/termupdate.sh" <args>'`.
  - `test_default_install`: run with `-n sfx -t seanfive -q`.
    - `~/.newterm` has the same bytes as `terminal/newterm/sfx.zsh`.
    - The theme has the same bytes as the repo copy.
    - The first three lines of `~/.zshrc` are `export ZSHCOLOR="cyan"`, `export ZSH_THEME="seanfive"` and `export NEWTERM="sfx"`.
    - `~/.zshrc` from line 7 onward has the same bytes as `terminal/zshrc`.
    - `~/.zshenv` has the same bytes as `terminal/zshenv`.
  - `test_legacy_new_prefix`: `-n new/sfx` gives the same `~/.newterm` bytes and `NEWTERM="sfx"`.
  - `test_unknown_profile_fails`: with an existing `~/.newterm` containing `keep`, `-n nosuch` exits non-zero and `keep` remains.
  - `test_none_profile`: after `-n none`, `~/.newterm` has the same bytes as `terminal/newterm/none.zsh`.
  - `test_rerun_preserves_color_no_stacking`: run with `-c 093`, then again with no `-c`. `assert_count ~/.zshrc 'export ZSHCOLOR=' 1` holds, and the value is `"093"`.
  - `test_p10k_theme`: `-t p10k` installs `~/.p10k.zsh` (same bytes) and sets `ZSH_THEME="powerlevel10k/powerlevel10k"`.
  - `test_debug_variant`: after `-z debug`, the header contains `export TERMDEBUG=true`.
  - `test_backups_written`: a second run creates `~/.zsh-backup/.zshrc-*-backup`.
  - `test_pull_failure_changes_nothing`: after a successful run, unset `TERMINAL_NO_PULL` and run `git -C "$TERMINAL_HOME" remote set-url origin "$SANDBOX/nowhere"`. The next run exits non-zero, the output contains `update failed`, and `~/.zshrc` keeps the same bytes as before.
  - `test_no_api_references`: `grep -rl 'api.seanhelling.com' terminal/ tools/ install.sh` returns only the paths in `tests/api-allowlist.txt`, which initially holds `terminal/themes/seanfive.zsh-theme`. Skip `install.sh` if it is missing.
- [ ] **Step 2: Run it.** Expected: FAIL.
- [ ] **Step 3: Port `termupdate.sh`, then edit `zshenv` and the `zshrc` function.** Regenerate the expected-diff file.
- [ ] **Step 4: Run all tests.** Run `bash tests/run`, then `zsh -n terminal/termupdate.sh terminal/zshrc terminal/zshenv`. Expected: all PASS.
- [ ] **Step 5: Commit:** `termupdate: install terminal files from the local checkout`.

---

### Task 5: `install.sh`, portability guard, CI and README

**Files:**
- Create:
  - `install.sh`
  - `tests/test_install.sh`
  - `tests/test_portability.sh`
  - `.github/workflows/ci.yml`
  - `README.md`
- Delete: `legacy/`

**Interfaces:**
- `install.sh [--no-deps]` is a bash script that also works as `curl -fsSL <raw url>/install.sh | bash -s -- …`.
  1. Require `git` and `zsh`.
  2. If `$TERMINAL_HOME` is missing, clone it. If it is a checkout, pull it. If it exists but is not a checkout, exit 1 and touch nothing.
  3. Unless `--no-deps`, run `bash "$TERMINAL_HOME/terminal/prep.sh"` with `DEBUG=false`.
  4. Run `zsh -c 'source "$TERMINAL_HOME/terminal/termupdate.sh" -n sfx -t seanfive -z standard -q'` with `TERMINAL_NO_PULL=1`.
  5. Print `exec zsh` as the next step, plus the scripts install one-liner as an optional extra.
  - It **does not** install the scripts.
- **CI,** with a matrix of `ubuntu-latest` and `macos-latest`. Steps:
  1. On Ubuntu, `apt-get install zsh`.
  2. `tools/render-newterm --check`.
  3. `shellcheck install.sh tools/render-newterm tests/run tests/*.sh`.
  4. `zsh -n terminal/termupdate.sh terminal/zshrc terminal/zshenv terminal/newterm/*.zsh`.
  5. `bash tests/run`, run on macOS as `/bin/bash tests/run`.

- [ ] **Step 1: Write the tests.**
  - `tests/test_install.sh`, each test starting with `sandbox; make_origin; mkdir -p "$HOME/.oh-my-zsh/custom/themes/powerlevel10k"`:
    - `test_fresh_install`: `bash "$REPO_ROOT/install.sh" --no-deps` exits 0, `$TERMINAL_HOME/.git` exists, and `~/.newterm`, `~/.zshrc` and `~/.zshenv` exist.
    - `test_does_not_install_scripts`: afterwards, `~/.bin` holds no symlinks, and nothing under `~/.local/share` other than `terminal` is created.
    - `test_rerun_is_idempotent`: after a second run, `assert_count ~/.zshrc 'export NEWTERM=' 1` holds.
    - `test_refuses_non_git_dir`: with `$TERMINAL_HOME` a plain directory containing `keep.txt`, the script exits non-zero and `keep.txt` survives.
  - `tests/test_portability.sh`:
    - `test_no_gnu_only_constructs`: `install.sh`, `tools/render-newterm`, `terminal/termupdate.sh` and `tests/*.sh` (excluding this file) contain none of `grep -P`, `grep -oP`, `readlink -f`, `realpath`, `mkdir --parents`, `mapfile`, `readarray`, `getopt ` or `declare -A`.
- [ ] **Step 2: Run them.** Expected: the install tests FAIL.
- [ ] **Step 3: Implement `install.sh`, `ci.yml` and `README.md`.** The README covers install, `termupdate` usage, editing a banner (`src/` then `tools/render-newterm`), the sibling `scripts` repo, and the fact that it is not published yet and existing machines are not migrated.
- [ ] **Step 4: Run the full suite** with `bash tests/run` and `/bin/bash tests/run`, plus `shellcheck`. Expected: all clean.
- [ ] **Step 5: Delete `legacy/` and commit:** `install: git-based installer, CI, README`.
