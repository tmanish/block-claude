#!/bin/sh
# Exercise real file operations on disposable fixtures. Never call system sudo.
set -eu
cd "$(dirname "$0")/.."
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
fixture="$dir/hosts"
# Source only the functions and constants. Override the path in this test process.
sed '/^main "\$@"$/d' block-claude > "$dir/lib.sh"
(
    . "$dir/lib.sh"
    hosts=$fixture
    as_root() {
        [ "$hosts" = "$fixture" ] || exit 90
        case "$1" in
            /usr/bin/dscacheutil|/usr/bin/killall) return 0 ;;
            /bin/mv) if [ "${fail_move:-0}" = 1 ]; then return 1; fi ;;
            /usr/bin/mktemp|/bin/cp|/usr/bin/tee|/usr/bin/sed|/bin/rm) ;;
            *) exit 91 ;;
        esac
        "$@"
    }
    sleep() { :; }
    flush_cache() { :; }
    resolve_target() {
        printf 'ip_address: 127.0.0.1\nipv6_address: ::1\n%s\n' "${extra:-}"
    }
    expect_fail() {
        set +e
        (set -e; main "$@") >"$dir/error" 2>&1
        status=$?
        set -e
        if [ "$status" -eq 0 ]; then echo "Unexpected success: $*" >&2; exit 1; fi
    }
    # Run in subshells so a failure trap cannot replace the test cleanup trap.
    printf '127.0.0.1 localhost\n# %s\n' "$target" > "$dir/original"
    cp "$dir/original" "$fixture"
    expect_fail bogus
    expect_fail check
    (main block)
    (main check)
    (main block)
    [ "$(grep -Fc 'local-claude-cdn-block' "$fixture")" -eq 2 ]
    cmp "$dir/original" "$dir"/hosts.before-claude-cdn-*
    extra='ip_address: 192.0.2.1'
    expect_fail check
    unset extra
    echo 'ok - install, check, backup, repeat, unexpected address'

    echo '127.0.0.1 unrelated.example' >> "$fixture"
    echo '127.0.0.1 unrelated.example' >> "$dir/original"
    (main undo)
    (main undo)
    cmp "$fixture" "$dir/original"
    echo 'ok - undo preserves later edits and can be repeated'

    printf '%s\n' "$v6" >> "$fixture"
    expect_fail check
    (main block)
    [ "$(grep -Fc "$v6" "$fixture")" -eq 1 ]
    (main undo)
    cmp "$fixture" "$dir/original"
    echo 'ok - partial install repaired'

    echo '192.0.2.2 alias.example S-CDN.Anthropic.com. # custom' >> "$fixture"
    cp "$fixture" "$dir/conflict"
    expect_fail block
    echo "$v4" >> "$fixture"
    (main undo)
    cmp "$fixture" "$dir/conflict"
    echo 'ok - unmanaged alias protected'

    printf '127.0.0.1 localhost' > "$fixture"
    cp "$fixture" "$dir/no-newline"
    fail_move=1
    expect_fail block
    unset fail_move
    cmp "$fixture" "$dir/no-newline"
    (main block)
    grep -Fxq '127.0.0.1 localhost' "$fixture"
    echo 'ok - failed rename and missing final newline'
)
