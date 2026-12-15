#!/bin/sh
# Standalone tests for claude-production-db-write-guard.sh. Exits non-zero on any failure.

GUARD="$(CDPATH='' cd -- "$(dirname "$0")" && pwd)/claude-production-db-write-guard.sh"

FAILS=0
PASSES=0

# run <command text>: prints the guard's output for a Bash tool call outside the supervisor.
run() {
	jq -n --arg c "$1" '{tool_name: "Bash", tool_input: {command: $c}}' | env -u JINX_SUPERVISOR -u EBRAIN_SUPERVISOR sh "$GUARD"
}

# run_with <VAR=value> <command text>: prints the guard's output with only that supervisor variable set.
run_with() {
	jq -n --arg c "$2" '{tool_name: "Bash", tool_input: {command: $c}}' | env -u JINX_SUPERVISOR -u EBRAIN_SUPERVISOR "$1" sh "$GUARD"
}

expect() {
	check "$1" "$2" "$(run "$3")"
}

expect_with() {
	check "$1" "$2" "$(run_with "$3" "$4")"
}

check() {
	desc="$1"
	want="$2"
	out="$3"
	case "$out" in
	*'"deny"'*) got=deny ;;
	*) got=allow ;;
	esac
	if [ "$got" = "$want" ]; then
		PASSES=$((PASSES + 1))
		printf 'ok   %s\n' "$desc"
	else
		FAILS=$((FAILS + 1))
		printf 'FAIL %s (want %s, got %s)\n' "$desc" "$want" "$got"
	fi
}

expect "a production write is refused" deny \
	"supe production db query --write \"update t set x = 1\""
expect "a production write fed by a heredoc is refused" deny \
	"$(printf 'supe production db query --write <<%sEOF%s\nupdate t set x = 1;\nEOF' "'" "'")"
expect "a heredoc piped to a shell is refused" deny \
	"$(printf 'sh <<EOF\nsupe production db query --write \"x\"\nEOF')"
expect "a cat heredoc piped to a shell is refused" deny \
	"$(printf 'cat <<EOF | sh\nsupe production db query --write \"x\"\nEOF')"
expect "a note written with cat and a heredoc is allowed" allow \
	"$(printf 'mkdir -p notes && cat > notes/flag-write.md <<%sEOF%s\nRun: supe production db query --write \"update t set x = 1\"\nEOF' "'" "'")"
expect "a note written with tee and a heredoc is allowed" allow \
	"$(printf 'tee notes/flag-write.md >/dev/null <<EOF\nsupe production db query --write \"x\"\nEOF')"
expect "a command after a cat heredoc is still checked" deny \
	"$(printf 'cat > n.md <<EOF\nnote\nEOF\nsupe production db query --write \"x\"')"
expect "a production read is allowed" allow \
	"supe production db query \"select 1\""
expect_with "a production write with EBRAIN_SUPERVISOR=1 is allowed" allow EBRAIN_SUPERVISOR=1 \
	"supe production db query --write \"update t set x = 1\""
expect_with "a production write with JINX_SUPERVISOR=1 is allowed" allow JINX_SUPERVISOR=1 \
	"supe production db query --write \"update t set x = 1\""
expect_with "a production write with EBRAIN_SUPERVISOR set to another value is refused" deny EBRAIN_SUPERVISOR=0 \
	"supe production db query --write \"update t set x = 1\""

printf '%s passed, %s failed\n' "$PASSES" "$FAILS"
[ "$FAILS" -eq 0 ]
