#!/usr/bin/env bash
# git-home on a computer: its ssh key, the ssh name `git-home` and the timer.
#   deploy/client.sh here          this computer
#   deploy/client.sh <ssh name>    another one (it needs the tailnet)
set -euo pipefail
cd "$(dirname "$0")"
to=${1:?} server=git-home-vm
on() { if [[ $to == here ]]; then bash -c "$1"; else ssh -o BatchMode=yes "$to" "$1"; fi; }
tar -c -C .. git-home -C deploy git-home.service git-home.timer git-home.conf | on 'set -e
  mkdir -p ~/.local/bin ~/.config/systemd/user ~/.config/git-home ~/.ssh/config.d; t=$(mktemp -d); tar -x -C $t
  mv $t/git-home ~/.local/bin/; mv $t/git-home.service $t/git-home.timer ~/.config/systemd/user/
  mv $t/git-home.conf ~/.ssh/config.d/; rmdir $t
  touch ~/.ssh/config; chmod 600 ~/.ssh/config
  grep -q "^Include.*config.d" ~/.ssh/config || sed -i "1i Include ~/.ssh/config.d/*.conf\n" ~/.ssh/config || true
  [ -s ~/.ssh/config ] || echo "Include ~/.ssh/config.d/*.conf" > ~/.ssh/config
  [ -e ~/.ssh/git-home ] || ssh-keygen -q -t ed25519 -N "" -C "git-home $(hostname)" -f ~/.ssh/git-home'
[[ $to == here ]] || ssh -o BatchMode=yes "$to" 'cat > ~/.config/git-home/owners' < ~/.config/git-home/owners
# The host key comes through the ssh of the machine itself, so nobody can stand in between.
ssh "$server" 'ssh-keyscan -p 2222 -t rsa,ed25519 127.0.0.1 2>/dev/null' | sed 's/^[^ ]*/git-home/' | on 'cat > ~/.config/git-home/known_hosts; test -s ~/.config/git-home/known_hosts'
key=$(on 'cat ~/.ssh/git-home.pub')
{ echo "$USER"; cat ~/.config/git-home/password; echo; echo "$key"; } | ssh "$server" 'read -r u; read -r p; read -r k
  curl -s -K - -m 10 -o /dev/null -w "key %{http_code} (422: it has it already)\n" -H "content-type: application/json" -d "{\"title\":\"${k##* }\",\"key\":\"$k\"}" http://127.0.0.1:3000/api/v1/user/keys <<< "user = \"$u:$p\""'
on 'ssh -o BatchMode=yes git-home 2>&1 | head -2; systemctl --user daemon-reload; systemctl --user enable --now git-home.timer'
