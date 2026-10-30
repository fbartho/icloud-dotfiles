#!/bin/sh
# Standalone tests for the repo-naming-patterns.sh checks in commit-msg and
# pre-commit. Exits non-zero on any failure.

HOOKS=$(CDPATH='' cd -- "$(dirname "$0")" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT INT TERM

ATTRIBUTION_GUARD_LOG="$WORK/guard.log"
export ATTRIBUTION_GUARD_LOG

FAILS=0
PASSES=0

pass() {
	PASSES=$((PASSES + 1))
	printf 'ok   %s\n' "$1"
}

fail() {
	FAILS=$((FAILS + 1))
	printf 'FAIL %s\n' "$1"
	[ -n "$2" ] && printf '     %s\n' "$2"
}

check() {
	desc="$1"
	shift
	if "$@"; then pass "$desc"; else fail "$desc"; fi
}

# make_repo <dir> <origin-url>
make_repo() {
	git init -q -b main "$1"
	git -C "$1" config core.hooksPath "$HOOKS"
	git -C "$1" config user.name "Test"
	git -C "$1" config user.email "test@example.com"
	git -C "$1" config commit.gpgsign false
	git -C "$1" remote add origin "$2"
	echo base >"$1/f"
	git -C "$1" add f
	git -C "$1" commit -q --no-verify -m "chore: base"
}

# commit_ok <repo> <subject> [<body>]; commits a fresh change to f.
commit_ok() {
	date +%s%N >>"$1/f"
	git -C "$1" add f
	git -C "$1" commit -q -m "$2" ${3:+-m "$3"} 2>"$WORK/err"
}

# ---- origin keys ------------------------------------------------------------

# shellcheck disable=SC1091 # the repository pre-commit hook runs shellcheck without -x
. "$HOOKS/repo-naming-patterns.sh"

for url in \
	git@github.com:mochicutiepie/monorepo.git \
	git@github.com:mochicutiepie/monorepo \
	ssh://git@github.com/mochicutiepie/monorepo.git \
	https://github.com/mochicutiepie/monorepo.git \
	https://github.com/MochiCutiePie/monorepo/ \
	https://user:token@github.com/mochicutiepie/monorepo; do
	check "key: $url" test "$(repo_naming_key "$url")" = github.com/mochicutiepie/monorepo
done
check "key: other repository differs" \
	test "$(repo_naming_key git@github.com:mochicutiepie/monorepo-tools.git)" != github.com/mochicutiepie/monorepo

# ---- commit-msg -------------------------------------------------------------

MONO="$WORK/mono"
OTHER="$WORK/other"
make_repo "$MONO" git@github.com:mochicutiepie/monorepo.git
make_repo "$OTHER" git@github.com:fbartho/cooksatlas.git

for subject in \
	"docs(db): adopt CooksAtlas wording" \
	"docs: match Cooks Atlas" \
	"docs: match cooks-atlas" \
	"refactor: port from cooks_atlas" \
	"docs: as in TaskRabbit" \
	"docs: as in task-rabbit" \
	"refactor: port TRClient" \
	"refactor: port TRClientFactory" \
	"refactor: port tr_client" \
	"refactor: port tr-client" \
	"docs: as in HomeCareAssistance" \
	"docs: as in homecare_assistance" \
	"docs: as in FitStar" \
	"refactor: port FitStarClient" \
	"docs: as in ngmoco" \
	"docs: as in DeNA" \
	"docs: per the Ebrain vault" \
	"chore: run ebrain agent-tasks" \
	"chore: use ebrain-wiki" \
	"docs: as in ReferenceProject" \
	"docs: as in referenceproject2"; do
	if commit_ok "$MONO" "$subject"; then
		fail "commit-msg mono: rejects '$subject'"
	else
		pass "commit-msg mono: rejects '$subject'"
		check "commit-msg mono: '$subject' names the line" grep -qF "line 1:$subject" "$WORK/err"
	fi
	check "commit-msg other: accepts '$subject'" commit_ok "$OTHER" "$subject"
done

if commit_ok "$MONO" "docs(db): adopt soft-delete wording" "Wording follows CooksAtlas."; then
	fail "commit-msg mono: rejects a body match"
else
	pass "commit-msg mono: rejects a body match"
	check "commit-msg mono: body match names line 3" grep -qF "line 3:Wording follows CooksAtlas." "$WORK/err"
fi

check "commit-msg mono: accepts a clean message" commit_ok "$MONO" "docs(db): adopt soft-delete wording"

for subject in \
	"fix: wrap str_client" \
	"fix: rename attrclient" \
	"fix: track the tracker" \
	"fix: call fitStart" \
	"fix: outfitStarted flag" \
	"docs: home care assistance options" \
	"docs: Denali trip" \
	"docs: denary digits" \
	"docs: Gardena office" \
	"fix: read dena_count" \
	"docs: webrain demo"; do
	check "commit-msg mono: accepts near miss '$subject'" commit_ok "$MONO" "$subject"
done

printf 'feat: x\n\n# CooksAtlas in a comment\n' >"$WORK/msg-comment"
# shellcheck disable=SC2016 # expanded by the inner sh
check "commit-msg mono: ignores a comment line" \
	sh -c 'cd "$1" && sh "$2/commit-msg" "$3"' _ "$MONO" "$HOOKS" "$WORK/msg-comment"

# git merge runs commit-msg on the merge message.
git -C "$MONO" checkout -q -b side
echo side >"$MONO/side"
git -C "$MONO" add side
git -C "$MONO" commit -q -m "feat: side"
git -C "$MONO" checkout -q main
commit_ok "$MONO" "feat: main"
if git -C "$MONO" merge -q --no-ff -m "Merge the CooksAtlas port" side 2>"$WORK/err"; then
	fail "commit-msg mono: rejects a merge message"
	git -C "$MONO" reset -q --hard HEAD~1
else
	pass "commit-msg mono: rejects a merge message"
	check "commit-msg mono: merge rejection comes from commit-msg" grep -qF "line 1:Merge the CooksAtlas port" "$WORK/err"
	git -C "$MONO" merge --abort 2>/dev/null
fi
check "commit-msg mono: accepts a clean merge message" \
	git -C "$MONO" merge -q --no-ff -m "Merge branch 'side'" side

# ---- pre-commit -------------------------------------------------------------

printf 'one\nAs in CooksAtlas.\nthree\n' >"$WORK/named"

cp "$WORK/named" "$MONO/doc.md"
git -C "$MONO" add doc.md
if git -C "$MONO" commit -q -m "docs: add doc" 2>"$WORK/err"; then
	fail "pre-commit mono: rejects a staged added line"
else
	pass "pre-commit mono: rejects a staged added line"
	check "pre-commit mono: names file and line" grep -qF "doc.md:2: As in CooksAtlas." "$WORK/err"
fi
git -C "$MONO" commit -q --no-verify -m "docs: add doc"

printf 'one\nAs in CooksAtlas.\nthree changed\n' >"$MONO/doc.md"
git -C "$MONO" add doc.md
check "pre-commit mono: accepts an unchanged context line" \
	git -C "$MONO" commit -q -m "docs: edit doc"

printf '++ ReferenceProject\n' >>"$MONO/doc.md"
git -C "$MONO" add doc.md
if git -C "$MONO" commit -q -m "docs: edit doc" 2>"$WORK/err"; then
	fail "pre-commit mono: rejects an added line that looks like a diff header"
else
	pass "pre-commit mono: rejects an added line that looks like a diff header"
fi
git -C "$MONO" reset -q --hard HEAD

echo clean >"$MONO/cooks-atlas.md"
git -C "$MONO" add cooks-atlas.md
if git -C "$MONO" commit -q -m "docs: add file" 2>"$WORK/err"; then
	fail "pre-commit mono: rejects an added path"
else
	pass "pre-commit mono: rejects an added path"
	check "pre-commit mono: names the path" grep -qF "staged path cooks-atlas.md" "$WORK/err"
fi
git -C "$MONO" reset -q --hard HEAD

cp "$WORK/named" "$OTHER/doc.md"
git -C "$OTHER" add doc.md
check "pre-commit other: accepts the same content" git -C "$OTHER" commit -q -m "docs: add doc"

# The repo-local pre-commit hook still runs, after a clean check.
for repo in "$MONO" "$OTHER"; do
	cat >"$repo/.git/hooks/pre-commit" <<EOF
#!/bin/sh
touch "$WORK/delegated"
EOF
	chmod +x "$repo/.git/hooks/pre-commit"
	rm -f "$WORK/delegated"
	commit_ok "$repo" "feat: delegated"
	check "pre-commit $(basename "$repo"): delegates to repo-local hook" test -e "$WORK/delegated"
	rm -f "$repo/.git/hooks/pre-commit"
done

# ---- worktree of a bare store -----------------------------------------------

BARE="$WORK/store.git"
git clone -q --bare "$MONO" "$BARE"
git -C "$BARE" remote set-url origin https://github.com/mochicutiepie/monorepo.git
git -C "$BARE" worktree add -q "$WORK/wt" -b wt main 2>/dev/null
git -C "$WORK/wt" config user.name "Test"
git -C "$WORK/wt" config user.email "test@example.com"
git -C "$WORK/wt" config commit.gpgsign false
git -C "$WORK/wt" config core.hooksPath "$HOOKS"
if commit_ok "$WORK/wt" "docs: as in CooksAtlas"; then
	fail "commit-msg bare-store worktree: rejects"
else
	pass "commit-msg bare-store worktree: rejects"
fi
cp "$WORK/named" "$WORK/wt/doc2.md"
git -C "$WORK/wt" add doc2.md
if git -C "$WORK/wt" commit -q -m "docs: add doc2" 2>/dev/null; then
	fail "pre-commit bare-store worktree: rejects"
else
	pass "pre-commit bare-store worktree: rejects"
fi

printf '\n%s passed, %s failed\n' "$PASSES" "$FAILS"
[ "$FAILS" -eq 0 ]
