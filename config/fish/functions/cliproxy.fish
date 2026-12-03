# `cliproxy studio|local|status` sets CLI_PROXY_API_ANTHROPIC_URL in this shell.
# Sessions read the variable at launch; running sessions keep their URL.
function cliproxy --description 'Point new Claude sessions at the Studio or local CLIProxyAPI'
	set -l endpoints "$HOME/.icloud-drive/dotfiles/config/cliproxy/endpoints"
	set -q CLIPROXY_ENDPOINTS; and set endpoints $CLIPROXY_ENDPOINTS
	set -l mode status
	set -q argv[1]; and set mode $argv[1]

	switch $mode
		case studio local
			set -l url (awk -v mode=$mode '$1 == mode { print $2; exit }' $endpoints)
			if test -z "$url"
				echo "cliproxy: no '$mode' endpoint in $endpoints" >&2
				return 1
			end
			set -gx CLI_PROXY_API_ANTHROPIC_URL $url
			echo "cliproxy: $mode ($url) for new sessions in this shell"
			# The probe carries no key, so 401 means up; 000 means nothing answers.
			set -l code (curl -s -o /dev/null -w '%{http_code}' --max-time 2 "$url/v1/models")
			if test "$code" = 000
				if test $mode = local
					echo "cliproxy: nothing answers on $url; open EasyCLIProxyAPI" >&2
				else
					echo "cliproxy: nothing answers on $url" >&2
				end
			end
		case status
			if not set -q CLI_PROXY_API_ANTHROPIC_URL; or test -z "$CLI_PROXY_API_ANTHROPIC_URL"
				echo "cliproxy: CLI_PROXY_API_ANTHROPIC_URL is unset" >&2
				return 1
			end
			set -l url $CLI_PROXY_API_ANTHROPIC_URL
			set -l name custom
			for candidate in studio local
				if test "$(awk -v mode=$candidate '$1 == mode { print $2; exit }' $endpoints)" = "$url"
					set name $candidate
					break
				end
			end
			set -l code (curl -s -o /dev/null -w '%{http_code}' --max-time 2 "$url/v1/models")
			if test "$code" = 000
				echo "$name $url: no answer"
				return 1
			end
			echo "$name $url: answers (HTTP $code)"
		case '*'
			echo "usage: cliproxy [studio|local|status]" >&2
			return 2
	end
end
