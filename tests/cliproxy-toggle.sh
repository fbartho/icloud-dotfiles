#!/usr/bin/env bash
# Sources config/cliproxy/cliproxy.sh in zsh with a stubbed curl, and checks that
# `cliproxy local` and `cliproxy studio` set CLI_PROXY_API_ANTHROPIC_URL from the endpoints file.
# Usage: tests/cliproxy-toggle.sh [dotfiles-dir]
set -euo pipefail

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

local_url="$(awk '$1 == "local" { print $2 }' "$repo/config/cliproxy/endpoints")"
studio_url="$(awk '$1 == "studio" { print $2 }' "$repo/config/cliproxy/endpoints")"

# The stub answers 401 on the Studio URL and nothing on the local one.
mkdir "$tmp/bin"
cat >"$tmp/bin/curl" <<STUB
#!/bin/sh
for arg; do last="\$arg"; done
case "\$last" in
	$studio_url/*) printf 401 ;;
	*) printf 000 ;;
esac
STUB
chmod +x "$tmp/bin/curl"

# shellcheck disable=SC2016 # the inner zsh expands these
if ! env -i HOME="$tmp" PATH="$tmp/bin:/usr/bin:/bin" CLIPROXY_ENDPOINTS="$repo/config/cliproxy/endpoints" \
	zsh -fc '
		source "$1"
		cliproxy local 2>"$2/local.err"
		print -r -- "local=$CLI_PROXY_API_ANTHROPIC_URL"
		cliproxy studio
		print -r -- "studio=$CLI_PROXY_API_ANTHROPIC_URL"
		cliproxy status
	' zsh "$repo/config/cliproxy/cliproxy.sh" "$tmp" >"$tmp/out.log" 2>&1; then
	cat "$tmp/out.log" >&2
	echo "FAIL: cliproxy exited nonzero" >&2
	exit 1
fi

fail() {
	cat "$tmp/out.log" >&2
	echo "FAIL: $1" >&2
	exit 1
}
grep -qx "local=$local_url" "$tmp/out.log" || fail "cliproxy local did not set $local_url"
grep -qx "studio=$studio_url" "$tmp/out.log" || fail "cliproxy studio did not set $studio_url"
grep -q "open EasyCLIProxyAPI" "$tmp/local.err" || fail "cliproxy local did not warn when nothing answers"
grep -qx "studio $studio_url: answers (HTTP 401)" "$tmp/out.log" || fail "cliproxy status did not report the Studio as up"
echo "ok"
