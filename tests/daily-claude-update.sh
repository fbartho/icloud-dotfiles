#!/usr/bin/env bash
# Runs launchd/libexec/com.fbartho.daily with stubbed claude and gh, and checks that a failing or
# hanging `claude update` makes the job exit nonzero while the changelog step still runs.
# Usage: tests/daily-claude-update.sh [dotfiles-dir]
set -euo pipefail

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# The script puts $HOME/.local/bin first on PATH, so the stubs live there.
bin="$tmp/.local/bin"
mkdir -p "$bin"
printf '#!/bin/sh\nexit 0\n' >"$bin/gh"
chmod +x "$bin/gh"
echo claude-changelog >"$tmp/commands"

fail() {
	cat "$tmp/out.log" >&2
	echo "FAIL: $1" >&2
	exit 1
}

# Usage: run <claude stub body> <expected exit status> [script args]
run() {
	local body="$1" want="$2" rc=0
	shift 2
	printf '#!/bin/sh\n%s\n' "$body" >"$bin/claude"
	chmod +x "$bin/claude"
	rm -rf "$tmp/store"
	env -i HOME="$tmp" DAILY_COMMANDS_FILE="$tmp/commands" CLAUDE_CHANGELOG_STORE="$tmp/store" CLAUDE_UPDATE_TIMEOUT=1 \
		/bin/bash "$repo/launchd/libexec/com.fbartho.daily" "$@" >"$tmp/out.log" 2>&1 || rc=$?
	[ "$rc" = "$want" ] || fail "exit status $rc, expected $want"
	[ -f "$tmp/store/last-refresh" ] || fail "changelog step did not run"
}

run 'exit 0' 0
run 'exit 3' 1
grep -q "claude update: exited 3$" "$tmp/out.log" || fail "update failure not logged with its status"
run 'exec sleep 30' 1
grep -q "claude update: timed out after 1s$" "$tmp/out.log" || fail "time limit not logged"
run 'exit 3' 0 --dry-run
grep -q "claude update: skipped (dry run)" "$tmp/out.log" || fail "dry run did not skip the update"
echo "ok"
