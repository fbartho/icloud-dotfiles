# Every zsh reads this file, including the non-interactive shells agents run, and
# .shell-common.sh sources it for bash. Keep it POSIX sh, silent, and fast.

# Rust
export CARGO_HOME="$HOME/.cargo"
export RUSTUP_HOME="$HOME/.rustup"
case ":$PATH:" in
	*":$CARGO_HOME/bin:"*) ;;
	*) export PATH="$CARGO_HOME/bin:$PATH" ;;
esac

# sccache; bin/setup-shell-symlinks copies these into the launchd plist, so rerun it after a change.
export SCCACHE_DIR="$HOME/.cache/sccache"
export SCCACHE_CACHE_SIZE=200G
export SCCACHE_IDLE_TIMEOUT=0
# Each monorepo worktree's .cargo/config.local.toml sets SCCACHE_BASEDIRS for its own builds,
# and every compile request carries it; the fallback list lives in sccache's default config file.
# An exported SCCACHE_BASEDIRS would reach every other build's requests, and SCCACHE_CONF would
# give servers another config file.
unset SCCACHE_CONF SCCACHE_BASEDIRS
# Proc-macro dylibs get an @rpath install name, so they are byte-identical across worktrees.
export CARGO_PROFILE_DEV_RPATH=true
# An absolute path, since a login shell reads this file before Homebrew is on PATH.
# A RUSTC_WRAPPER the caller sets, even to empty, is kept, except one naming a candidate
# below, which a parent shell resolved and this file resolves again.
case "${RUSTC_WRAPPER-}" in
	"$CARGO_HOME/bin/sccache" | /opt/homebrew/bin/sccache | /usr/local/bin/sccache) unset RUSTC_WRAPPER ;;
esac
if [ -z "${RUSTC_WRAPPER+set}" ]; then
	for _sccache in "$CARGO_HOME/bin/sccache" /opt/homebrew/bin/sccache /usr/local/bin/sccache "$(command -v sccache 2>/dev/null)"; do
		if [ -n "$_sccache" ] && [ -x "$_sccache" ]; then
			export RUSTC_WRAPPER="$_sccache"
			break
		fi
	done
	unset _sccache
fi

# JavaScript package caches
export npm_config_cache="$HOME/.cache/js/npm"
export BUN_INSTALL_CACHE_DIR="$HOME/.cache/js/bun"
# pnpm 11 and later; pnpm 9 and 10 read the same paths from config/pnpm/rc.
export pnpm_config_store_dir="$HOME/.cache/js/pnpm/store"
export pnpm_config_cache_dir="$HOME/.cache/js/pnpm/cache"
# Yarn caches are set in ~/.yarnrc (classic) and ~/.yarnrc.yml (Berry). Both Yarns read
# YARN_CACHE_FOLDER, and Yarn classic reads YARN_GLOBAL_FOLDER as its global-package
# folder, so neither is exported.

# Shared configuration. A login zsh loads it from .zprofile instead, after /etc/zprofile's
# path_helper has reordered PATH. Bash sources this file from .shell-common.sh, so skip it there.
if [ -n "$ZSH_VERSION" ]; then
	case $- in
		*l*) ;;
		*) . "$HOME/.shell-common.sh" ;;
	esac
fi
