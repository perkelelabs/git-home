#!/usr/bin/env bash
# The git server (Forgejo) on its machine: the ssh name `git-home-vm`, with podman, tailscale and sudo.
#   deploy/server.sh install   the container, a user with your login name (password: ~/.config/git-home/password)
#   deploy/server.sh join      brings web and git to the tailnet; shows a link to log in the first time
set -euo pipefail
cd "$(dirname "$0")"
server=git-home-vm
case ${1:-} in
install)
  ssh "$server" 'sudo tee /etc/containers/systemd/forgejo.container >/dev/null
    sudo touch /etc/forgejo.env
    sudo install -d -o 1000 -g 1000 -m 700 /var/lib/forgejo/data
    sudo podman pull -q codeberg.org/forgejo/forgejo:17-rootless
    sudo systemctl daemon-reload && sudo systemctl enable -q --now podman-auto-update.timer && sudo systemctl restart forgejo
    for _ in $(seq 60); do curl -sf -m 3 http://127.0.0.1:3000/api/healthz >/dev/null && break; sleep 1; done
    curl -sf -m 3 http://127.0.0.1:3000/api/healthz | head -3' < forgejo.container
  if ! ssh "$server" 'sudo podman exec forgejo forgejo admin user list' | grep -qw "$USER"; then
    umask 077; mkdir -p ~/.config/git-home
    [[ -s ~/.config/git-home/password ]] || head -c 18 /dev/urandom | base64 | tr -d '+/=\n' > ~/.config/git-home/password
    ssh "$server" 'read -r u; read -r p; sudo podman exec forgejo forgejo admin user create --admin --username "$u" --email "$u@git-home.invalid" --must-change-password=false --password "$p"' < <(echo "$USER"; cat ~/.config/git-home/password; echo) | tail -1
  fi
  ;;
join)
  ssh "$server" 'sudo tailscale up --hostname=git && sudo tailscale serve --bg 3000 >/dev/null && sudo tailscale serve --bg --tcp 2222 tcp://127.0.0.1:2222 >/dev/null
    name=$(tailscale status --json | python3 -c "import json,sys; print(json.load(sys.stdin)[\"Self\"][\"DNSName\"].rstrip(\".\"))")
    printf "FORGEJO__server__ROOT_URL=https://%s/\nFORGEJO__server__SSH_DOMAIN=%s\n" "$name" "$name" | sudo tee /etc/forgejo.env >/dev/null
    sudo systemctl restart forgejo; sudo tailscale serve status'
  ;;
*) sed -n 2,5p "$0"; exit 2 ;;
esac
