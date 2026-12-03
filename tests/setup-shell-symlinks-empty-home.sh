#!/usr/bin/env bash
# Runs bin/setup-shell-symlinks against an empty HOME, as on a new Mac, and checks that it
# finishes and links nvm's default-packages before nvm itself is installed.
# Usage: tests/setup-shell-symlinks-empty-home.sh [dotfiles-dir]
set -euo pipefail

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
home="$(mktemp -d)"
trap 'rm -rf "$home"' EXIT

# The script resolves the repository through ~/.icloud-drive/dotfiles.
mkdir "$home/icloud"
ln -s "$repo" "$home/icloud/dotfiles"
ln -s "$home/icloud" "$home/.icloud-drive"
mkdir -p "$home/Library/Mobile Documents/iCloud~md~obsidian/Documents/Ebrain"

if ! env -i HOME="$home" PATH=/usr/bin:/bin:/usr/sbin:/sbin bash "$repo/bin/setup-shell-symlinks" >"$home/out.log" 2>&1; then
	cat "$home/out.log" >&2
	echo "FAIL: setup-shell-symlinks exited nonzero on an empty HOME" >&2
	exit 1
fi
if [ ! -L "$home/.nvm/default-packages" ]; then
	echo "FAIL: ~/.nvm/default-packages is not linked" >&2
	exit 1
fi
if [ ! -L "$home/.ebrain-vault" ]; then
	echo "FAIL: ~/.ebrain-vault is not linked" >&2
	exit 1
fi
echo "ok"
