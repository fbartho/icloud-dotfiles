# .bash_profile - Bash login shell entry point; bash reads it instead of .profile when it exists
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
