# shellcheck shell=bash
# The generated newterm banners must equal the live API's output byte for byte.

NEWTERM_PROFILES="sfx staticflux sfxl sfxlow core aws awsl hetzner do sean mc mimocad megan mh test basic none"

for _p in $NEWTERM_PROFILES; do
    eval "test_${_p}_matches_golden() {
        assert_same_bytes \"\$REPO_ROOT/tests/golden/newterm/${_p}\" \"\$REPO_ROOT/terminal/newterm/${_p}.zsh\"
    }"
done
unset _p

test_render_check_clean() {
    "$REPO_ROOT/tools/render-newterm" --check
}

test_render_check_detects_stale() {
    sandbox
    local copy="$SANDBOX/copy" out rc=0
    mkdir -p "$copy"
    (cd "$REPO_ROOT" && tar --exclude=.git --exclude=.superpowers -cf - .) | (cd "$copy" && tar -xf -)
    printf 'x' >> "$copy/terminal/newterm/sfx.zsh"
    out="$("$copy/tools/render-newterm" --check 2>&1)" || rc=$?
    [ "$rc" -eq 1 ] || _fail "expected exit 1 from --check on a stale file, got $rc"
    case "$out" in *sfx.zsh*) ;; *) _fail "--check did not name sfx.zsh: $out" ;; esac
}

test_generated_profiles_parse() {
    local p
    for p in $NEWTERM_PROFILES; do
        zsh -n "$REPO_ROOT/terminal/newterm/$p.zsh" || _fail "zsh -n failed for $p"
    done
}

test_out_requires_a_value() {
    local out rc=0
    out="$("$REPO_ROOT/tools/render-newterm" --out 2>&1)" || rc=$?
    [ "$rc" -ne 0 ] || _fail "--out with no directory should fail"
    case "$out" in *"--out needs"*) ;; *) _fail "unclear message: $out" ;; esac
}

test_banner_never_prompts_for_sudo() {
    local hits
    hits="$(grep -lE 'sudo virt-what' "$REPO_ROOT"/terminal/newterm/*.zsh || true)"
    [ -z "$hits" ] || _fail "banners that can prompt for sudo: $hits"
}

test_banner_virt_what_only_with_passwordless_sudo() {
    local f
    for f in "$REPO_ROOT"/terminal/newterm/*.zsh; do
        grep -q 'virt-what' "$f" || continue
        assert_contains "$f" 'SUDO_STAT -eq 0'
        assert_contains "$f" 'sudo -n virt-what'
    done
}

test_banner_uses_saved_virt_what() {
    local f
    for f in "$REPO_ROOT"/terminal/newterm/*.zsh; do
        grep -q 'virt-what' "$f" || continue
        assert_contains "$f" '.cache/terminal/virt-what'
    done
}

test_banner_says_metal_in_lowercase() {
    local f
    for f in "$REPO_ROOT"/terminal/newterm/src/template.zsh "$REPO_ROOT"/terminal/newterm/*.zsh; do
        if grep -n 'Metal' "$f"; then _fail "capitalised Metal in $f"; fi
    done
}
