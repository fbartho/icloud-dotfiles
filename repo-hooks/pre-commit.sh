#!/bin/sh
# Dotfiles-only pre-commit hook: ShellCheck the staged content of staged *.sh files.
# The global git-hooks/pre-commit shim delegates here once this file is linked as the repository-local hook (see README.md).

if ! command -v shellcheck >/dev/null 2>&1; then
	echo "pre-commit: shellcheck is not installed (brew install shellcheck)" >&2
	exit 1
fi

staged=$(git diff --cached --name-only --diff-filter=ACMR -z -- '*.sh' | tr '\0' '\n')
[ -n "$staged" ] || exit 0

tmp=$(mktemp -d) || exit 1
trap 'rm -rf "$tmp"' EXIT

# The index copy, at its repository path, so the check sees what is being committed.
git diff --cached --name-only --diff-filter=ACMR -z -- '*.sh' | git checkout-index --prefix="$tmp/" -z --stdin || exit 1

cd "$tmp" || exit 1
printf '%s\n' "$staged" | while IFS= read -r path; do
	shellcheck "$path" || echo "failed" >"$tmp/.shellcheck-failed"
done

if [ -e "$tmp/.shellcheck-failed" ]; then
	echo "pre-commit: ShellCheck findings above; fix them and stage again" >&2
	exit 1
fi
