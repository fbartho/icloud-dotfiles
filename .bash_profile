# The following lines were added by Docker Desktop to add commands to your PATH.
export PATH="$PATH:/Users/fbarthelemy/.docker/bin"
# End of Docker Desktop section.

# .bash_profile - Bash login shell entry point; bash reads it instead of .profile when it exists

# Interactive login shells under the macOS bash 3.2 switch to Homebrew's bash when it is installed; a -c command stays on the bash that received it.
if [[ $- == *i* ]] && [ -z "$BASH_EXECUTION_STRING" ] && [ "${BASH_VERSINFO[0]}" -lt 4 ]; then
	for _brew_bash in /opt/homebrew/bin/bash /usr/local/bin/bash; do
		[ -x "$_brew_bash" ] && exec "$_brew_bash" -l
	done
	unset _brew_bash
fi

. "$HOME/.profile"

# conda init manages the marked block; the guard sits outside the markers so a rerun keeps it.
if [ -z "$AI_AGENT" ] && [[ $- == *i* ]]; then
# >>> conda initialize >>>
# !! Contents within this block are managed by 'conda init' !!
__conda_setup="$('/Users/fbarthelemy/Code/miniconda3/bin/conda' 'shell.bash' 'hook' 2> /dev/null)"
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
fi
