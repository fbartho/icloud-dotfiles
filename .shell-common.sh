# shellcheck shell=bash
# .shell-common.sh - Shared shell configuration (bash and zsh)
# Sourced by .zshenv (non-login zsh), .zprofile (login zsh), and .profile (bash)
# Fish and nushell have their own native translations
#
# Non-interactive shells, including agents' shells, run only the cheap exports, PATH
# setup, and alias and function definitions: anything that forks, prints, starts a
# daemon, or loads secrets sits in a `case $- in *i*)` block.

# Not exported, so every new shell loads it once.
[ -n "$SHELL_COMMON_LOADED" ] && return 0
SHELL_COMMON_LOADED=1

# Moves $1 to the front of PATH, so a PATH reordered by path_helper or inherited from a parent shell keeps this precedence.
_path_front() {
    while :; do
        case ":$PATH:" in
            *":$1:"*) PATH=":$PATH:"; PATH="${PATH%%":$1:"*}:${PATH#*":$1:"}"; PATH="${PATH#:}"; PATH="${PATH%:}" ;;
            *) break ;;
        esac
    done
    PATH="$1${PATH:+:$PATH}"
}
_path_back() {
    case ":$PATH:" in
        *":$1:"*) ;;
        *) PATH="${PATH:+$PATH:}$1" ;;
    esac
}

# XDG Base Directory (makes nushell use ~/.config/nushell/)
export XDG_CONFIG_HOME="$HOME/.config"

# Detect AI agents and set unified variable
# Known: CLAUDECODE, GEMINI_CLI, CURSOR_TRACE_ID, AIDER
if [ -n "$CLAUDECODE" ] || [ -n "$GEMINI_CLI" ] || [ -n "$CURSOR_TRACE_ID" ] || [ -n "$AIDER" ]; then
    export AI_AGENT=1
fi

# Random shell prompt emoji - affects sh-compatible shells (but not fish, nu)
SHELL_PROMPTS=(
    '$' '☀' '⭐'
    '🍀' '🌎' '⛄' '🌊' '💩' '🔥'
    '🍺' '🥟' '🥘' '🍛' '🍣' '🍹'
    '🚀' '🌙' '✨' '🪐' '☄️' '💫'
    '🌸' '🌵' '🍄' '🌴' '🦋' '🌈'
    '🦊' '🐙' '🦉' '🐢' '🐳' '🦎'
    '⚡' '💎' '🎯' '🔮' '🎲' '⚓'
    '👾' '🤖' '👻' '🎃' '🍕' '🌮'
)
export SHELL_EMOJI="${SHELL_PROMPTS[$((RANDOM % ${#SHELL_PROMPTS[@]}))]}"

# Homebrew (Apple Silicon vs Intel): the static equivalent of `brew shellenv`, which forks Ruby.
if [ -x /opt/homebrew/bin/brew ]; then
    export HOMEBREW_PREFIX="/opt/homebrew"
    export HOMEBREW_REPOSITORY="/opt/homebrew"
    alias oldbrew="/usr/local/bin/brew"
else
    export HOMEBREW_PREFIX="/usr/local"
    export HOMEBREW_REPOSITORY="/usr/local/Homebrew"
fi
export HOMEBREW_CELLAR="$HOMEBREW_PREFIX/Cellar"
_path_front "$HOMEBREW_PREFIX/sbin"
_path_front "$HOMEBREW_PREFIX/bin"
case ":${INFOPATH:-}:" in
    *":$HOMEBREW_PREFIX/share/info:"*) ;;
    *) export INFOPATH="$HOMEBREW_PREFIX/share/info:${INFOPATH:-}" ;;
esac
if [ -n "$ZSH_VERSION" ]; then
    case ":$FPATH:" in
        *":$HOMEBREW_PREFIX/share/zsh/site-functions:"*) ;;
        *) FPATH="$HOMEBREW_PREFIX/share/zsh/site-functions${FPATH:+:$FPATH}" ;;
    esac
fi

# Core environment variables
export EDITOR=emacs
export CODE_DIR="$HOME/Code"
export ICLOUD_DRIVE="$HOME/.icloud-drive"
case $- in *i*) GPG_TTY=$(tty); export GPG_TTY ;; esac

# Obsidian Personal Management Vault:
export EBRAIN_ABSOLUTE_ROOT="/Users/fbarthelemy/Library/Mobile Documents/iCloud~md~obsidian/Documents/Ebrain"
# export EBRAIN_ABSOLUTE_ROOT="/Users/fbarthelemy/.ebrain-vault/Ebrain"
export EBRAIN_ROOT="/Users/fbarthelemy/.ebrain-vault"
export EBRAIN_SCRIPTS="${EBRAIN_ROOT}/.scripts"
export EBRAIN_CLAUDE_PLUGIN="${EBRAIN_SCRIPTS}/claude-plugin"

# NVM (Node Version Manager): non-interactive shells get the default version's bin without loading nvm.
export NVM_DIR="$HOME/.nvm"
unset npm_config_prefix
unset PREFIX
# shellcheck source=/dev/null
case $- in
    *i*) [ -s "$NVM_DIR/nvm.sh" ] && . "$NVM_DIR/nvm.sh" ;;
    *)
        if [ -r "$NVM_DIR/alias/default" ]; then
            read -r _nvm_default < "$NVM_DIR/alias/default"
            [ -d "$NVM_DIR/versions/node/$_nvm_default/bin" ] && _path_front "$NVM_DIR/versions/node/$_nvm_default/bin"
            unset _nvm_default
        fi
        ;;
esac

# rbenv (Ruby) and pyenv (Python): non-interactive shells get the shims without the init.
if command -v rbenv >/dev/null 2>&1; then
    case $- in
        *i*) eval "$(rbenv init -)" ;;
        *) _path_front "${RBENV_ROOT:-$HOME/.rbenv}/shims" ;;
    esac
fi
if command -v pyenv >/dev/null 2>&1; then
    export PYENV_ROOT="$HOME/.pyenv"
    case $- in
        *i*) eval "$(pyenv init -)" ;;
        *) _path_front "$PYENV_ROOT/shims" ;;
    esac
fi

# Rust, sccache, and JavaScript caches: zsh has already read .zshenv; bash never does
# shellcheck source=/dev/null
[ -z "$ZSH_VERSION" ] && [ -f "$HOME/.zshenv" ] && . "$HOME/.zshenv"

# Espressif Xtensa Rust toolchain (espup): on-demand, because the export sets LIBCLANG_PATH globally
export ESPUP_EXPORT_FILE="$HOME/.config/espup/export-esp.sh"
esp-env() {
    # shellcheck source=/dev/null
    . "$ESPUP_EXPORT_FILE"
}

# PATH additions
_path_front "$EBRAIN_SCRIPTS/bin"
_path_front "$HOME/.bun/bin"
_path_front "$HOME/.bin"
_path_front "$HOME/.local/bin"
_path_front "$CODE_DIR/go_use/bin"
_path_front "/usr/local/sbin"

# TeX Live (BasicTeX via Homebrew)
[ -d "/Library/TeX/texbin" ] && _path_back "/Library/TeX/texbin"

# Android SDK
export ANDROID_HOME="$HOME/Library/Android/sdk"
if [ -d "$ANDROID_HOME" ]; then
    _path_back "$ANDROID_HOME/emulator"
    _path_back "$ANDROID_HOME/tools"
    _path_back "$ANDROID_HOME/tools/bin"
    _path_back "$ANDROID_HOME/platform-tools"
fi

# OpenSSL
_path_front "/usr/local/opt/openssl/bin"
case ":${LIBRARY_PATH:-}:" in
    *":/usr/local/opt/openssl/lib/:"*) ;;
    *) export LIBRARY_PATH="${LIBRARY_PATH:+$LIBRARY_PATH:}/usr/local/opt/openssl/lib/" ;;
esac

# GSL
_path_front "/usr/local/opt/gsl@1/bin"

# Docker Desktop CLI tools
_path_back "$HOME/.docker/bin"

export PATH

case $- in
    *i*)
        # Source private environment variables (encrypted disk image)
        # shellcheck source=/dev/null
        [ -f "/Volumes/secure-dotfiles/.env" ] && . "/Volumes/secure-dotfiles/.env"

        # GPG agent
        if [ -S ~/.gnupg/S.gpg-agent ]; then
            [ -z "$AI_AGENT" ] && echo "[gpg-agent]: status is good."
        else
            eval "$(gpg-agent --daemon 2>/dev/null)"
        fi
        ;;
esac

# Increase file descriptor limit
ulimit -n 10000

# Aliases and functions for every shell but a zsh script, where zsh would expand the aliases.
# shellcheck source=/dev/null
if [ -z "$ZSH_SCRIPT" ] && [ -f "$HOME/.aliases.sh" ]; then
    . "$HOME/.aliases.sh"
fi

case $- in
    *i*)
        # Use default node version
        if [ -n "$AI_AGENT" ]; then
            nvm use default --silent 2>/dev/null
        else
            nvm use default
        fi

        # Activate yarn berry
        command -v corepack >/dev/null 2>&1 && corepack enable 2>/dev/null

        # go_use utility
        if command -v go_use_aliases >/dev/null 2>&1; then
            # shellcheck source=/dev/null
            . "$(which go_use_aliases)"
            # shellcheck source=/dev/null
            . "$(which go_use_fixup_env)"
        fi
        ;;
esac

unset -f _path_front _path_back

# conda python ML Model framework (lazy-loaded)
# Defines a stub function that bootstraps conda on first use
conda() {
    unset -f conda
    # shellcheck source=/dev/null
    source "$HOME/Code/miniconda3/bin/activate"
    conda init --all >/dev/null 2>&1
    conda "$@"
}
