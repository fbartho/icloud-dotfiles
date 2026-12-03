#!/usr/bin/env bash
# Runs bin/git-prune-merged-remote against a throwaway bare remote and a clone, with a stubbed gh
# reporting one open pull request and two merged ones, and checks selection, exclusions, dry run, and deletion.
# Usage: tests/git-prune-merged-remote.sh [dotfiles-dir]
set -euo pipefail

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
tool="$repo/bin/git-prune-merged-remote"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

mkdir "$tmp/bin" "$tmp/home"
cat >"$tmp/bin/gh" <<STUB
#!/bin/sh
case "\$*" in
	auth*) exit 0 ;;
	*--state\ merged*) cat "$tmp/merged-prs" ;;
	pr*) echo fb/open-pr ;;
	*) exit 1 ;;
esac
STUB
chmod +x "$tmp/bin/gh"

export HOME="$tmp/home" PATH="$tmp/bin:$PATH"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null
export GIT_AUTHOR_NAME=t GIT_AUTHOR_EMAIL=t@example.com GIT_COMMITTER_NAME=t GIT_COMMITTER_EMAIL=t@example.com

git init --quiet --bare -b main "$tmp/remote.git"
git clone --quiet "$tmp/remote.git" "$tmp/clone" 2>/dev/null
cd "$tmp/clone"
git commit --quiet --allow-empty -m root
merged=(fb/merged-a fb/merged-b fb/open-pr fb/keep-me other/merged release/1 deploy-prod master)
for branch in "${merged[@]}"; do
	git branch "$branch"
done
git checkout --quiet -b fb/unmerged
git commit --quiet --allow-empty -m unmerged
# fb/squashed's tip is its merged pull request's head; fb/moved gained a commit after its pull request merged.
git checkout --quiet -b fb/squashed main
git commit --quiet --allow-empty -m squashed
echo "fb/squashed $(git rev-parse HEAD)" >"$tmp/merged-prs"
git checkout --quiet -b fb/moved main
git commit --quiet --allow-empty -m moved
echo "fb/moved $(git rev-parse HEAD)" >>"$tmp/merged-prs"
git commit --quiet --allow-empty -m after-merge
git checkout --quiet main
git push --quiet origin main "${merged[@]}" fb/unmerged fb/squashed fb/moved 2>/dev/null
git remote set-head origin main >/dev/null

fail() {
	echo "FAIL: $1" >&2
	exit 1
}
remote_has() {
	git --git-dir="$tmp/remote.git" show-ref --verify --quiet "refs/heads/$1"
}

out="$("$tool" --keep 'fb/keep-*')"
for branch in fb/merged-a fb/merged-b other/merged fb/squashed; do
	grep -qx "    $branch" <<<"$out" || fail "dry run did not list $branch"
done
grep -qx "  squash-merged 1" <<<"$out" || fail "dry run did not group fb/squashed as squash-merged"
for branch in fb/moved fb/unmerged fb/open-pr fb/keep-me release/1 deploy-prod master main; do
	grep -qx "    $branch" <<<"$out" && fail "dry run listed excluded $branch"
done
grep -q "open pull request check: checked" <<<"$out" || fail "dry run did not report the pull request check"
remote_has fb/merged-a || fail "dry run deleted a remote branch"

git config --add prune-merged-remote.keep "other/*"
out="$("$tool" --keep "fb/keep-*")"
grep -qx "    other/merged" <<<"$out" && fail "config keep glob did not exclude other/merged"
grep -qF "keeping fb/keep-* other/*" <<<"$out" || fail "header did not name the keep globs"
git config --unset-all prune-merged-remote.keep

out="$("$tool" --prefix fb/ --keep 'fb/keep-*')"
grep -qx "    other/merged" <<<"$out" && fail "--prefix fb/ listed other/merged"
grep -qx "  fb/ 2" <<<"$out" || fail "--prefix fb/ did not group two fb/ branches"

git clone --quiet --bare "$tmp/remote.git" "$tmp/store.git"
git -C "$tmp/store.git" config remote.origin.fetch '+refs/heads/*:refs/remotes/origin/*'
out="$(cd "$tmp/store.git" && "$tool" --prefix fb/ --keep 'fb/keep-*')"
grep -qx "  fb/ 2" <<<"$out" || fail "dry run in a bare store did not list two fb/ branches"

# fb/merged-b is checked out in a worktree, so its local branch survives.
git worktree add --quiet "$tmp/wt" fb/merged-b
"$tool" --prefix fb/ --keep 'fb/keep-*' --delete >"$tmp/delete.log" 2>&1 || {
	cat "$tmp/delete.log" >&2
	fail "--delete exited nonzero"
}
for branch in fb/merged-a fb/merged-b fb/squashed; do
	remote_has "$branch" && fail "--delete left $branch on the remote"
done
for branch in fb/unmerged fb/moved fb/open-pr fb/keep-me other/merged; do
	remote_has "$branch" || fail "--delete removed $branch from the remote"
done
git show-ref --verify --quiet refs/heads/fb/merged-a && fail "--delete left the local fb/merged-a"
git show-ref --verify --quiet refs/heads/fb/merged-b || fail "--delete removed a branch checked out in a worktree"
git show-ref --verify --quiet refs/heads/fb/unmerged || fail "--delete removed the local fb/unmerged"
git show-ref --verify --quiet refs/heads/fb/squashed && fail "--delete left the local fb/squashed"
git show-ref --verify --quiet refs/heads/fb/moved || fail "--delete removed the local fb/moved"

# A pre-push hook that needs a working tree, like the global hooks, must still run from a bare store.
git branch fb/merged-c
git push --quiet origin fb/merged-c 2>/dev/null
cat >"$tmp/store.git/hooks/pre-push" <<'HOOK'
#!/bin/sh
git rev-parse --is-inside-work-tree 2>/dev/null | grep -qx true || { echo "not inside a git work tree" >&2; exit 1; }
HOOK
chmod +x "$tmp/store.git/hooks/pre-push"
if (cd "$tmp/store.git" && "$tool" --prefix fb/merged-c --delete) >"$tmp/bare.log" 2>&1; then
	fail "--delete from a bare store without a worktree succeeded"
fi
grep -q "rerun --delete from a worktree" "$tmp/bare.log" || fail "bare store without a worktree gave no worktree message"
remote_has fb/merged-c || fail "bare store without a worktree deleted a remote branch"
git -C "$tmp/store.git" worktree add --quiet "$tmp/store-main" main
(cd "$tmp/store.git" && "$tool" --prefix fb/merged-c --delete) >"$tmp/bare.log" 2>&1 || {
	cat "$tmp/bare.log" >&2
	fail "--delete from a bare store with a worktree exited nonzero"
}
remote_has fb/merged-c && fail "--delete from a bare store left fb/merged-c on the remote"
echo "ok"
