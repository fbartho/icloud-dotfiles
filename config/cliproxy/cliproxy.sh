# shellcheck shell=bash
# Sourced by zsh and bash: `cliproxy studio|local|status` sets CLI_PROXY_API_ANTHROPIC_URL in this shell.
# Sessions read the variable at launch; running sessions keep their URL.

_cliproxy_url() {
	awk -v mode="$1" '$1 == mode { print $2; exit }' "${CLIPROXY_ENDPOINTS:-$HOME/.icloud-drive/dotfiles/config/cliproxy/endpoints}"
}

# Prints the HTTP status, or 000 when nothing answers. The probe carries no key, so 401 means up.
_cliproxy_probe() {
	curl -s -o /dev/null -w '%{http_code}' --max-time 2 "$1/v1/models"
}

cliproxy() {
	local mode="${1:-status}" url code
	case "$mode" in
		studio | local)
			url="$(_cliproxy_url "$mode")"
			if [ -z "$url" ]; then
				echo "cliproxy: no '$mode' endpoint in ${CLIPROXY_ENDPOINTS:-$HOME/.icloud-drive/dotfiles/config/cliproxy/endpoints}" >&2
				return 1
			fi
			export CLI_PROXY_API_ANTHROPIC_URL="$url"
			echo "cliproxy: $mode ($url) for new sessions in this shell"
			code="$(_cliproxy_probe "$url")"
			if [ "$code" = 000 ]; then
				if [ "$mode" = local ]; then
					echo "cliproxy: nothing answers on $url; open EasyCLIProxyAPI" >&2
				else
					echo "cliproxy: nothing answers on $url" >&2
				fi
			fi
			;;
		status)
			url="${CLI_PROXY_API_ANTHROPIC_URL:-}"
			if [ -z "$url" ]; then
				echo "cliproxy: CLI_PROXY_API_ANTHROPIC_URL is unset" >&2
				return 1
			fi
			local name
			for name in studio local; do
				[ "$(_cliproxy_url "$name")" = "$url" ] && break
				name=custom
			done
			code="$(_cliproxy_probe "$url")"
			if [ "$code" = 000 ]; then
				echo "$name $url: no answer"
				return 1
			fi
			echo "$name $url: answers (HTTP $code)"
			;;
		*)
			echo "usage: cliproxy [studio|local|status]" >&2
			return 2
			;;
	esac
}
