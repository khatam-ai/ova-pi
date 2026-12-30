#!/bin/sh
set -eu

dir=${PI_DIR:-/home/pi/.pi}
listen=${PI_LISTEN:-0.0.0.0}
port=${PI_PORT:-8799}
ova=${OVA_DIR:-/home/pi/Projects/khatam-ai/ova}

if [ "$(id -u)" = 0 ]; then
	mkdir -p "$ova" "$dir" /home/pi /home/pi/.local/share/containers
	# The file vault key is created beside the data directory. That parent must be writable by pi.
	chown pi:pi "$(dirname "$dir")" "$dir" /home/pi
	chown -R pi:pi "$ova" "$dir" /home/pi
	runtime=/run/user/$(id -u pi)
	mkdir -p "$runtime"
	chown pi:pi "$runtime"
	chmod 700 "$runtime"
	exec su --preserve-environment -s /bin/sh pi "$0" "$@"
fi
export XDG_RUNTIME_DIR="/run/user/$(id -u)"
repo=${OVA_REPO:-git@github.com:khatam-ai/ova.git}
model=${PI_MODEL:-grok-4.7}
thinking=${PI_THINKING:-high}

case $model in
	*[!A-Za-z0-9._-]*) echo "ova-pi: PI_MODEL has characters models.json will not take" >&2; exit 1 ;;
esac
case $thinking in
	off|minimal|low|medium|high|xhigh|max) ;;
	*) echo "ova-pi: PI_THINKING must be a Pi thinking level" >&2; exit 1 ;;
esac

mkdir -p "$HOME/.ssh" "$ova"
chmod 700 "$HOME/.ssh"

if [ -n "${GITHUB_SSH_KEY_B64:-}" ]; then
	printf '%s' "$GITHUB_SSH_KEY_B64" | base64 -d > "$HOME/.ssh/id_ed25519"
	chmod 600 "$HOME/.ssh/id_ed25519"
elif [ -f /run/secrets/github_ssh_key ]; then
	cp /run/secrets/github_ssh_key "$HOME/.ssh/id_ed25519"
	chmod 600 "$HOME/.ssh/id_ed25519"
fi
if [ -f "$HOME/.ssh/id_ed25519" ]; then
	cat > "$HOME/.ssh/config" <<'EOF'
Host github.com
  User git
  IdentityFile ~/.ssh/id_ed25519
  IdentitiesOnly yes
  UserKnownHostsFile /etc/ssh/ssh_known_hosts
EOF
	chmod 600 "$HOME/.ssh/config"
fi

git config --global user.name "${GIT_AUTHOR_NAME:-ova-pi}"
git config --global user.email "${GIT_AUTHOR_EMAIL:-ova-pi@localhost}"
git config --global init.defaultBranch main

if [ -n "${GH_TOKEN:-}" ]; then
	gh auth setup-git
	if [ ! -f "$HOME/.ssh/id_ed25519" ]; then
		git config --global url."https://github.com/".insteadOf "git@github.com:"
	fi
fi

if [ ! -d "$ova/.git" ]; then
	if [ ! -f "$HOME/.ssh/id_ed25519" ] && [ -z "${GH_TOKEN:-}" ]; then
		echo "ova-pi: need GITHUB_SSH_KEY_B64 or GH_TOKEN to clone $repo" >&2
		exit 1
	fi
	git clone -- "$repo" "$ova"
fi
if [ -f "$HOME/.ssh/id_ed25519" ] && [ -d "$ova/.git" ]; then
	git -C "$ova" remote set-url origin "$repo"
fi
unset GITHUB_SSH_KEY_B64

if [ -f "$dir/pi.json" ]; then
	sed -i "s|/var/lib/ova|$ova|g" "$dir/pi.json"
fi

mkdir -p "$dir"
mkdir -p "$HOME/.config/billion-context" "$HOME/.local/share/billion-context"
if [ ! -f "$HOME/.config/billion-context/billion-context.json" ] || grep -q '"match": "api.x.ai"' "$HOME/.config/billion-context/billion-context.json"; then
	cat > "$HOME/.config/billion-context/billion-context.json" <<'EOF'
{
  "port": 8787,
  "host": "127.0.0.1",
  "modelEndpointPatterns": [
    { "match": "https://api.x.ai", "wire": "responses" }
  ]
}
EOF
fi
bili start >> "$dir/bili.log" 2>&1 &
i=0
while [ "$i" -lt 50 ]; do
	if python3 -c 'import socket; s=socket.create_connection(("127.0.0.1",8787),1); s.close()' 2>/dev/null; then
		break
	fi
	i=$((i + 1))
	sleep 0.2
done
if ! python3 -c 'import socket; s=socket.create_connection(("127.0.0.1",8787),1); s.close()' 2>/dev/null; then
	echo "ova-pi: bili did not listen on 127.0.0.1:8787" >&2
	tail -n 40 "$dir/bili.log" >&2 || true
	exit 1
fi
cat > "$dir/models.json" <<'EOF'
{
  "providers": {
    "xai": { "baseUrl": "http://127.0.0.1:8787/bili/https://api.x.ai/v1" }
  }
}
EOF
chmod 644 "$dir/models.json"
if [ ! -f "$dir/pi.json" ]; then
	cat > "$dir/pi.json" <<EOF
{
  "kinds": {
    "pi.sessions.defaults": {
      "value": {
        "model": {
          "provider": { "thing": "pi.providers.xai:xai" },
          "model": "$model",
          "thinking": "$thinking"
        },
        "location": {
          "kind": "folder",
          "location": {
            "machine": { "thing": "pi.environments.this-device" },
            "folder": "$ova"
          }
        }
      }
    }
  }
}
EOF
	chmod 644 "$dir/pi.json"
fi

# Owner write, no write for group or others. Pi refuses a config file others can write.
chmod 700 "$dir"
chmod 644 "$dir/models.json" "$dir/pi.json"
if [ ! -w "$dir" ] || [ ! -w "$dir/models.json" ] || [ ! -w "$dir/pi.json" ]; then
	echo "ova-pi: $(id) cannot write $dir/models.json or $dir/pi.json" >&2
	ls -ld "$dir" "$dir/models.json" "$dir/pi.json" >&2
	exit 1
fi

set -- server --dir "$dir" --host "$listen" --port "$port"
if [ -n "${PI_PUBLIC_HOST:-}" ]; then
	set -- "$@" --public-host "$PI_PUBLIC_HOST"
fi

exec pi-roam "$@"
