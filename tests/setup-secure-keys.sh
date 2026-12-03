#!/usr/bin/env bash
# Runs bin/setup-secure-keys against an empty HOME with stub `diskutil`, `gpg`, `gpgconf`, and
# `pinentry-mac`, and a placeholder image, so no real image is attached and no real gpg runs.
# Usage: tests/setup-secure-keys.sh [dotfiles-dir]
set -euo pipefail

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
root="$(mktemp -d)"
trap 'rm -rf "$root"' EXIT
fpr="9D2B3E7C1526516EE90FAF126FF43C49A5D473EF"

mkdir -p "$root/stubs"
cat >"$root/stubs/diskutil" <<'EOF'
#!/bin/sh
echo "diskutil $*" >>"$CALLS"
if [ "$1 $2" = "image attach" ]; then
	while [ $# -gt 0 ]; do
		[ "$1" = "--mountPoint" ] && mount_point="$2"
		shift
	done
	echo "image-private" >"$mount_point/id_rsa"
	echo "image-public" >"$mount_point/id_rsa.pub"
	echo "gpg-private" >"$mount_point/keybase-pgp.private"
	printf '/dev/disk9\tGUID_partition_scheme\n/dev/disk9s1\tApple_HFS\t%s\n' "$mount_point"
fi
EOF
cat >"$root/stubs/gpg" <<'EOF'
#!/bin/sh
case "$1" in
	--list-secret-keys) echo "gpg $*" >>"$CALLS"; [ -e "$HOME/has-gpg-key" ] ;;
	--import-ownertrust) echo "gpg $* $(cat)" >>"$CALLS" ;;
	--import) echo "gpg --import $(cat "$2")" >>"$CALLS" ;;
	*) exit 2 ;;
esac
EOF
cat >"$root/stubs/gpgconf" <<'EOF'
#!/bin/sh
echo "gpgconf $*" >>"$CALLS"
EOF
printf '#!/bin/sh\n' >"$root/stubs/pinentry-mac"
chmod +x "$root/stubs"/*

fail() {
	cat "$home/out.log" >&2
	echo "FAIL ($case_name): $1" >&2
	exit 1
}

# Usage: run <case-name> [script-args…]; sets home, calls, and status.
run() {
	case_name="$1"
	shift
	home="$root/$case_name"
	calls="$home/calls.log"
	mkdir -p "$home"
	touch "$home/secure.dmg" "$calls"
	status=0
	env -i HOME="$home" CALLS="$calls" SECURE_DMG="$home/secure.dmg" TMPDIR="$home" \
		PATH="$root/stubs:/usr/bin:/bin:/usr/sbin:/sbin" \
		bash "$repo/bin/setup-secure-keys" "$@" >"$home/out.log" 2>&1 || status=$?
}

prepare_present() {
	mkdir -p "$root/$1/.ssh" "$root/$1/.gnupg"
	touch "$root/$1/has-gpg-key"
	echo "existing" >"$root/$1/.ssh/id_rsa"
	echo "pinentry-program /somewhere/pinentry-mac" >"$root/$1/.gnupg/gpg-agent.conf"
}

prepare_present both-present
run both-present
[ "$status" -eq 0 ] || fail "exited $status"
if grep -q '^diskutil' "$calls"; then fail "attached the image although both keys are present"; fi

run both-missing --dry-run
[ "$status" -eq 0 ] || fail "exited $status"
if grep -q '^diskutil\|^gpg --import\|^gpgconf' "$calls"; then fail "changed something during --dry-run"; fi
[ ! -e "$home/.ssh" ] || fail "created the .ssh directory during --dry-run"
grep -q 'would attach read-only' "$home/out.log" || fail "dry run does not say it would attach the image"

run both-missing
[ "$status" -eq 0 ] || fail "exited $status"
grep -q "^diskutil image attach --readOnly --nobrowse --mountPoint .* $home/secure.dmg\$" "$calls" || fail "image not attached read-only and hidden from Finder"
grep -qx "gpg --import gpg-private" "$calls" || fail "keybase-pgp.private not imported"
grep -qx "gpg --import-ownertrust $fpr:6:" "$calls" || fail "ultimate trust not set"
grep -qx "diskutil eject /dev/disk9" "$calls" || fail "image not detached"
[ "$(cat "$home/.ssh/id_rsa")" = "image-private" ] || fail "id_rsa not copied"
[ "$(stat -f %Lp "$home/.ssh/id_rsa")" = 600 ] || fail "id_rsa mode is not 600"
[ "$(stat -f %Lp "$home/.ssh/id_rsa.pub")" = 644 ] || fail "id_rsa.pub mode is not 644"
[ "$(stat -f %Lp "$home/.ssh")" = 700 ] || fail "the .ssh directory mode is not 700"
grep -qx "pinentry-program $root/stubs/pinentry-mac" "$home/.gnupg/gpg-agent.conf" || fail "gpg-agent not pointed at pinentry-mac"
grep -q 'Save in Keychain' "$home/out.log" || fail "passphrase instructions missing"

prepare_present gpg-missing
rm "$root/gpg-missing/has-gpg-key"
run gpg-missing
[ "$status" -eq 0 ] || fail "exited $status"
grep -qx "gpg --import gpg-private" "$calls" || fail "keybase-pgp.private not imported"
[ "$(cat "$home/.ssh/id_rsa")" = "existing" ] || fail "overwrote the existing id_rsa"
[ ! -e "$home/.ssh/id_rsa.pub" ] || fail "copied id_rsa.pub beside an existing id_rsa"

echo "ok"
