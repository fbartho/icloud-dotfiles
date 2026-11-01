# .zshrc - Zsh interactive shell configuration
# Runs for each new interactive terminal

# Minimal setup for AI agents
if [[ -n "$AI_AGENT" ]]; then
    PS1='$ '
    # /etc/zshrc points HISTFILE at ~/.zsh_history before this file runs.
    HISTFILE=~/.zsh_history_agent
    return
fi

# ---------------------
# Zsh Options
# ---------------------
setopt HIST_IGNORE_DUPS       # Don't record duplicate commands
setopt HIST_IGNORE_SPACE      # Don't record commands starting with space
setopt SHARE_HISTORY          # Share history between sessions
setopt APPEND_HISTORY         # Append to history file
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000

# Session-only commands: agent resumes, attaches, and prompts.
# Return 2 keeps a command in this shell's history but out of HISTFILE.
_hist_session_only() {
    emulate -L zsh
    local line=${1%$'\n'}
    # Orca's tab restore types `/exit` into the shell.
    [[ $line == /exit ]] && return 2
    [[ $line == *claude*'Application Support/orca/'* ]] && return 2
    [[ $line =~ "(claude|codex)[[:space:]].*(-r|--resume|resume|attach)['\"]?[[:space:]]+['\"]?[0-9a-f]{8}" ]] && return 2
    local -a words=(${(z)line})
    [[ $words[1] == claude ]] || return 0
    [[ $line == 'claude --init "/start-day"' ]] && return 0
    (( $words[(I)--init] )) && return 2
    # A prompt: a quoted argument with a space, or three bare words in a row.
    local w run=0
    for w in $words[2,-1]; do
        [[ $w == (\;|\&\&|\|\||\||\&) ]] && break
        w=${(Q)w}
        [[ $w == *[[:space:]]* ]] && return 2
        if [[ $w == -* ]]; then
            run=0
        else
            (( run == 0 )) && [[ $w == (auth|mcp|plugin|plugins|update|doctor|config|install|setup-token|migrate-installer) ]] && return 0
            (( ++run >= 3 )) && return 2
        fi
    done
    return 0
}
autoload -Uz add-zsh-hook
add-zsh-hook zshaddhistory _hist_session_only

# ---------------------
# Completions
# ---------------------
autoload -Uz compinit && compinit

# NVM bash completion (works in zsh)
[ -s "$NVM_DIR/bash_completion" ] && source "$NVM_DIR/bash_completion"

# ---------------------
# Antidote Plugin Manager
# ---------------------
source /opt/homebrew/opt/antidote/share/antidote/antidote.zsh
antidote load ${ZDOTDIR:-$HOME}/.zsh_plugins.txt

# ---------------------
# Starship Prompt
# ---------------------
eval "$(starship init zsh)"

# ---------------------
# Zsh-specific aliases
# ---------------------
alias resource="unset SHELL_COMMON_LOADED && source ~/.zshrc && source ~/.zprofile"

# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('/Users/fbarthelemy/Code/miniconda3/bin/conda' 'shell.zsh' 'hook' 2> /dev/null)"
if [ $? -eq 0 ]; then
    eval "$__conda_setup"
else
    if [ -f "/Users/fbarthelemy/Code/miniconda3/etc/profile.d/conda.sh" ]; then
        . "/Users/fbarthelemy/Code/miniconda3/etc/profile.d/conda.sh"
    else
        export PATH="/Users/fbarthelemy/Code/miniconda3/bin:$PATH"
    fi
fi
unset __conda_setup
# <<< conda initialize <<<


# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/fbarthelemy/Downloads/google-cloud-sdk/path.zsh.inc' ]; then . '/Users/fbarthelemy/Downloads/google-cloud-sdk/path.zsh.inc'; fi

# The next line enables shell command completion for gcloud.
if [ -f '/Users/fbarthelemy/Downloads/google-cloud-sdk/completion.zsh.inc' ]; then . '/Users/fbarthelemy/Downloads/google-cloud-sdk/completion.zsh.inc'; fi

# bun completions
[ -s "/Users/fbarthelemy/.bun/_bun" ] && source "/Users/fbarthelemy/.bun/_bun"
