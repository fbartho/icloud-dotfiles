# .aliases.nu - Nushell aliases

# `source` needs a parse-time path and rejects a missing file; `source null` is a no-op.
const work_aliases_file = ($nu.home-dir | path join ".icloud-drive/dotfiles-private/work_aliases.nu")
const work_aliases = if ($work_aliases_file | path exists) { $work_aliases_file } else { null }
source $work_aliases

# Reload config (nushell can't alias `source`, use exec)
def resource [] { exec nu }

# Git shortcuts
alias gst = git status
alias gb = git branch
alias gba = git branch -a
alias gc = git commit -v
alias gca = git commit -v -a
alias gd = git diff
alias gl = git pull
alias gp = git push
alias glog = git log --abbrev-commit --pretty=oneline
alias gco = git checkout
alias gg = git grep -n
alias grh = git reset --HARD
alias hub = git

# Open GitUp at repo root
def gitup [] { ^open -a GitUp (git rev-parse --show-toplevel) }

# macOS system
alias lock = /System/Library/CoreServices/Menu\ Extras/User.menu/Contents/Resources/CGSession -suspend
alias saferestart = osascript -e 'tell app "System Events" to restart'
alias safeshutdown = osascript -e 'tell app "System Events" to shut down'
alias sleepnow = pmset sleepnow
alias displaysleepnow = pmset displaysleepnow
alias fix_dns = sudo killall -HUP mDNSResponder
alias restartdns = fix_dns
alias chrome = ^open -a "Google Chrome"
alias lsregister = /System/Library/Frameworks/CoreServices.framework/Versions/A/Frameworks/LaunchServices.framework/Versions/A/Support/lsregister

# iOS Simulator
alias simshot = xcrun simctl io booted screenshot
alias simaddmedia = xcrun simctl addmedia booted
alias simopenurl = xcrun simctl openurl booted
alias simappcontainer = xcrun simctl get_app_container booted

# Time Machine
alias timemachine_info = sudo tmutil listbackups
alias timemachine_start = sudo tmutil startbackup
alias timemachine_stop = sudo tmutil stopbackup
alias timemachine_boost = sudo sysctl debug.lowpri_throttle_enabled=0
alias timemachine_regular = sudo sysctl debug.lowpri_throttle_enabled=1

# System info
def versions [] {
    print (sw_vers)
    print "---"
    print (xcodebuild -version)
}

# Node modules helpers
def find_node_modules [] {
    glob **/node_modules --depth 10 | where ($it | path type) == "dir"
}

def nuke_node_modules [] {
    find_node_modules | each {|dir| rm -rf $dir }
}

# Open Xcode workspace/project
def openx [] {
    let workspace = (glob "*.xcworkspace" | first)
    if ($workspace | is-not-empty) {
        xed $workspace
        return
    }

    let project = (glob "*.xcodeproj" | first)
    if ($project | is-not-empty) {
        xed $project
        return
    }

    if ("Package.swift" | path exists) {
        xed "Package.swift"
        return
    }

    print "No Xcode files to open."
}

alias xcp = openx
def podxcp [] { pod install; openx }

# dotfiles-private's `claude` replaces this one; launching Claude without the harness is never silent.
def --wrapped claude [...args] {
	error make --unspanned { msg: "claude aliases not registered, use the full path to claude to invoke it without your harness" }
}

const agentic_aliases_file = ($nu.home-dir | path join ".icloud-drive/dotfiles-private/agentic_aliases.nu")
const agentic_aliases = if ($agentic_aliases_file | path exists) { $agentic_aliases_file } else { null }
source $agentic_aliases

# `cliproxy studio|local|status` sets CLI_PROXY_API_ANTHROPIC_URL in this shell.
# Sessions read the variable at launch; running sessions keep their URL.
def --env cliproxy [mode: string = "status"] {
	let endpoints_file = ($env.CLIPROXY_ENDPOINTS? | default $"($env.HOME)/.icloud-drive/dotfiles/config/cliproxy/endpoints")
	let endpoints = (open --raw $endpoints_file | lines | where {|l| $l != "" and not ($l | str starts-with "#") } | parse "{mode} {url}")
	# The probe carries no key, so 401 means up; 000 means nothing answers.
	let probe = {|url| ^curl -s -o /dev/null -w '%{http_code}' --max-time 2 $"($url)/v1/models" | complete | get stdout | str trim }
	match $mode {
		"studio" | "local" => {
			let url = ($endpoints | where mode == $mode | get url.0?)
			if $url == null { error make --unspanned { msg: $"cliproxy: no '($mode)' endpoint in ($endpoints_file)" } }
			$env.CLI_PROXY_API_ANTHROPIC_URL = $url
			print $"cliproxy: ($mode) \(($url)\) for new sessions in this shell"
			if (do $probe $url) == "000" {
				let hint = if $mode == "local" { "; open EasyCLIProxyAPI" } else { "" }
				print -e $"cliproxy: nothing answers on ($url)($hint)"
			}
		}
		"status" => {
			let url = ($env.CLI_PROXY_API_ANTHROPIC_URL? | default "")
			if $url == "" { error make --unspanned { msg: "cliproxy: CLI_PROXY_API_ANTHROPIC_URL is unset" } }
			let name = ($endpoints | where url == $url | get mode.0? | default "custom")
			let code = (do $probe $url)
			if $code == "000" { error make --unspanned { msg: $"($name) ($url): no answer" } }
			print $"($name) ($url): answers \(HTTP ($code)\)"
		}
		_ => { error make --unspanned { msg: "usage: cliproxy [studio|local|status]" } }
	}
}
