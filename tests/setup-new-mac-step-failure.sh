#!/usr/bin/env bash
# Runs bin/setup-new-mac against an empty HOME with stub tools and step scripts, where
# `brew bundle install` of Brewfile.basics fails. Checks that the later steps still run, that the
# run exits nonzero naming the failed step, and that brew sees XDG_CONFIG_HOME, which decides
# where Homebrew stores tap trust.
# Usage: tests/setup-new-mac-step-failure.sh [dotfiles-dir]
set -euo pipefail

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
home="$(mktemp -d)"
trap 'rm -rf "$home"' EXIT

dotfiles="$home/Library/Mobile Documents/com~apple~CloudDocs/dotfiles"
mkdir -p "$dotfiles/bin" "$home/stubs"
cp "$repo/bin/setup-new-mac" "$dotfiles/bin/"
touch "$dotfiles/Brewfile.basics" "$dotfiles/Brewfile.globals"
calls="$home/calls.log"

for step in setup-macos-defaults setup-rust setup-shell-symlinks setup-node setup-herdr setup-secure-keys; do
	printf '#!/bin/sh\necho %s >> "%s"\n' "$step" "$calls" > "$dotfiles/bin/$step"
	chmod +x "$dotfiles/bin/$step"
done

cat > "$home/stubs/brew" <<EOF
#!/bin/sh
echo "brew \$* XDG_CONFIG_HOME=\${XDG_CONFIG_HOME:-}" >> "$calls"
case "\$*" in
	*Brewfile.basics*) exit 1 ;;
esac
EOF
for tool in claude sudo open; do
	printf '#!/bin/sh\n' > "$home/stubs/$tool"
done
chmod +x "$home/stubs"/*

status=0
env -i HOME="$home" PATH="$home/stubs:/usr/bin:/bin:/usr/sbin:/sbin" PRIVATE_DIR="$home/no-private" \
	bash "$dotfiles/bin/setup-new-mac" > "$home/out.log" 2>&1 || status=$?

fail() {
	cat "$home/out.log" >&2
	echo "FAIL: $1" >&2
	exit 1
}
[ "$status" -ne 0 ] || fail "setup-new-mac exited zero although Brewfile.basics failed"
grep -q '✗ Brewfile.basics' "$home/out.log" || fail "the summary does not name Brewfile.basics"
for step in setup-macos-defaults setup-rust setup-shell-symlinks setup-node setup-herdr setup-secure-keys; do
	grep -qx "$step" "$calls" || fail "$step did not run after Brewfile.basics failed"
done
grep -q "brew bundle install --file=.*Brewfile.globals" "$calls" || fail "Brewfile.globals was not installed"
if grep '^brew bundle' "$calls" | grep -qv "XDG_CONFIG_HOME=$home/.config\$"; then
	fail "brew bundle ran without XDG_CONFIG_HOME=\$HOME/.config"
fi
echo "ok"
