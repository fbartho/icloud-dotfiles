# Non-interactive shells load this file too, so it only defines: nothing forks, prints, or reads secrets until invoked.
# `if` keeps the exit status 0 when the secure volume is unmounted.
if [ -f "/Volumes/secure-dotfiles/work_aliases.sh" ]; then . "/Volumes/secure-dotfiles/work_aliases.sh"; fi
# Interactive only: an alias in it holds a credential, and Claude Code writes non-interactive shells' aliases to plaintext snapshot files.
case $- in
    *i*) if [ -f "/Volumes/secure-dotfiles/other_aliases.sh" ]; then . "/Volumes/secure-dotfiles/other_aliases.sh"; fi ;;
esac
alias resource="source ~/.profile"

alias open="open2"
alias up="svn up"
alias st="svn st"
alias octave="exec '/Applications/Octave.app/Contents/Resources/bin/octave'"

alias lock="/System/Library/CoreServices/Menu\ Extras/User.menu/Contents/Resources/CGSession -suspend"
alias saferestart="osascript -e 'tell app \"System Events\" to restart'"
alias safeshutdown="osascript -e 'tell app \"System Events\" to shut down'"
alias sleepnow="pmset sleepnow"
alias displaysleepnow="pmset displaysleepnow"

# Strip ANSI color codes from stdin
alias strip_color="sed -e 's/\x1b\[[0-9;]*m//g'"

# Single quotes defer `nvm current` to run time; nvm is loaded only in interactive shells.
alias nvm_upgrade_stable='nvm install stable --reinstall-packages-from=$(nvm current)'

alias timemachine_info="sudo tmutil listbackups"
alias timemachine_start="sudo tmutil startbackup"
alias timemachine_stop="sudo tmutil stopbackup"
# One time boost time machine priority
alias timemachine_boost="sudo sysctl debug.lowpri\_throttle_enabled=0"
alias timemachine_regular="sudo sysctl debug.lowpri\_throttle_enabled=1"

# Get the system & xcode versions!
alias versions="{ sw_vers; echo "---"; xcodebuild -version; }"

alias rmsvn="find ./ -name .svn -exec rm -rf {} \;"
alias rmnonsvn="svn status | grep ? | awk '{print \$2}' | xargs rm -rf"

alias find_node_modules="find . -name 'node_modules' -type d -prune -print"
alias nuke_node_modules="find . -name 'node_modules' -type d -prune -print -exec rm -rf '{}' \;"

alias simshot="xcrun simctl io booted screenshot" # output-path
alias simaddmedia="xcrun simctl addmedia booted" # path-to-media
alias simopenurl="xcrun simctl openurl booted" # url
alias simappcontainer="xcrun simctl get_app_container booted" # com.bundle.identifier
alias lsregister=/System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister

# Open Xcodeworkspace but fallback to xcodeproj
# alias xcp="open *.xc*"
# alias xcp="if [ \"$(ls *.xcworkspace 2> /dev/null | wc -l)\" != \"       0\" ]; then    open *.xcworkspace; else    open *.xcodeproj; fi"
openx() {
    fileToOpen='';
    find . -maxdepth 1 -name *.xcworkspace -print0 | while IFS= read -r -d '' file; do
        fileToOpen=$file
    done

    if [ -n "$fileToOpen" ]
    then
        echo $fileToOpen
        xed $fileToOpen
    else
        find . -maxdepth 1 -name *.xcodeproj -print0 | while IFS= read -r -d '' file; do
            fileToOpen=$file
        done

        if [ -n "$fileToOpen" ]
        then
            echo $fileToOpen
            xed $fileToOpen
        else
            find . -maxdepth 1 -name Package.swift -print0 | while IFS= read -r -d '' file; do
                fileToOpen=$file
            done

            if [ -n "$fileToOpen" ]
            then
                echo $fileToOpen
                xed $fileToOpen
            else
                echo "No xcode files to open."
            fi
        fi
    fi
}

# Shorthand version of "openx", use "xcp" instead.
alias xcp="openx"

alias chrome="open -a \"Google Chrome\""

alias podxcp="pod install && xcp"

alias esp="open -a Espresso "
alias na="rm -rf build/Debug/*.app"

alias gb="git branch"
alias gba="git branch -a"
alias gc="git commit -v"
alias gca="git commit -v -a"
alias gd="git diff"
alias gl="git pull"
alias gp="git push"
alias gst="git status"
alias glog="git log --abbrev-commit --pretty=oneline "
alias grh="git reset --HARD"
alias gco="git co"
alias gpb="push_branch"
alias glhc="git lh | pbcopy"
alias gg="git grep -n"

alias hub="git"

alias broforce="sudo /Users/fbarthelemy/Library/Application\ Support/Steam/SteamApps/common/Broforce/Broforce.app/Contents/MacOS/Broforce"
alias pa="sudo ~/Library/Application\ Support/Steam/SteamApps/common/Planetary\ Annihilation/PA.app/Contents/MacOS/PA"

# A `fix_audio` alias already in the shell would shadow the function, and zsh would expand it in the definition.
unalias fix_audio 2>/dev/null
fix_audio() {
    sudo kill -9 $(ps ax | grep 'coreaudio[a-z]' | awk '{print $1}')
}
alias restartsound="fix_audio"
alias fix_dns="sudo killall -HUP mDNSResponder"
alias restartdns="fix_dns"

# Removes duplicated lines keeping the first instance of a line.
alias uniq_inplace="awk '!x[\$0]++'"
alias uniq_inplace_latest="tail -r | uniq_inplace | tail -r"

alias hca_helm='HTTPS_PROXY=localhost:8888 helm'
alias hca_kubectl='HTTPS_PROXY=localhost:8888 winpty kubectl'

# if command tac doesn't exist add an alias to tail -r
if ! command -v tac &> /dev/null; then
    alias tac="tail -r"
fi

if [ -f "/Volumes/secure-dotfiles/agentic_aliases.sh" ]; then . "/Volumes/secure-dotfiles/agentic_aliases.sh"; fi
