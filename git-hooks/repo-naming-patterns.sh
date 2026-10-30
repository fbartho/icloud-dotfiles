#!/bin/sh
# Per-repository reject lists of names that a repository's commit messages and
# staged additions never carry. POSIX sh, sourced by commit-msg and pre-commit.
# The names live only here, never in the repositories they guard.
# Each list line is an extended regex, matched case-insensitively; see
# attribution-patterns.sh for the word-boundary syntax.
# Add a repository: define its list, then add its origin key to
# repo_naming_patterns. The key is host/owner/name, lowercase.

# shellcheck disable=SC2034 # read by repo_naming_patterns
# A pattern bounded at an edge leaves ordinary words and identifiers
# containing the name alone ("str_client", "fitStart", "denali").
REPO_NAMING_SCL_MONOREPO='
cooks ?[-_]?atlas
task ?[-_]?rabbit
[[:<:]]tr[-_]?client
homecare[-_]?assistance
fit[-_]?star([^t]|$)
ngmoco
[[:<:]]dena[[:>:]]
[[:<:]]ebrain
referenceproject[0-9]*
'

# Prints the origin key for a remote URL: host/owner/name, lowercase, with
# the scheme, user, and .git suffix removed. Covers the HTTPS, ssh://, and
# scp-style (git@host:owner/name) forms.
# Usage: repo_naming_key <url>
repo_naming_key() {
	printf '%s\n' "$1" | tr '[:upper:]' '[:lower:]' | sed -E '
		s#^[a-z+]+://##
		s#^[^@/]*@##
		s#^([^/:]+):#\1/#
		s#/+$##
		s#\.git$##
	'
}

# Prints the reject list for the repository at the working directory, or
# nothing for a repository without one.
repo_naming_patterns() {
	case "$(repo_naming_key "$(git config --get remote.origin.url 2>/dev/null)")" in
	github.com/mochicutiepie/monorepo) printf '%s\n' "$REPO_NAMING_SCL_MONOREPO" ;;
	esac
}

# Prints the rule for a rejection; one rule covers every list.
repo_naming_rule() {
	echo "this repository never names another project, nor says a rule came from one; reword without the name"
}
