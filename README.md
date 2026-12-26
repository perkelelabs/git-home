# git-home

A git server of your own with a copy of all your projects: Forgejo on a small machine, only in your
tailnet. GitHub stays for what is shared; nothing goes there by itself.

- `git-home`: a timer on each computer pushes the branches and tags of all own projects below `~/dev`
  every ten minutes. `git-home status` shows what could not be pushed.
- Own: no remote on a web host, or a remote of an owner in `~/.config/git-home/owners` (one name per
  line, such as your GitHub login). A line there that starts with `/` leaves out a folder (`/work`).
- `~/dev/a/b` is `git-home:<user>/a.b`. Get a project on a new computer: `git clone git-home:<user>/a.b`.
- A branch on the server never goes back to an older commit: a computer that is behind "waits". A
  rewritten branch replaces the old one, and the server keeps the old commits in its reflog for 90 days.
- What is not committed is in it as versions (`refs/keep/`), when `osmosis keep` runs on the computer.
- Not in it: stashes, what git ignores, and files of Git LFS (their push needs the hook of LFS).
- Deleted branches and projects stay on the server.

## Setup

The server is any Linux with podman, tailscale, python3 and passwordless sudo. Give it the name
`git-home-vm` in `~/.ssh/config`, and put your GitHub logins in `~/.config/git-home/owners`. Then:

    deploy/server.sh install    # Forgejo and its user; the password is in ~/.config/git-home/password
    deploy/server.sh join       # the tailnet; the machine gets the name `git`
    deploy/client.sh here       # this computer
    deploy/client.sh <ssh name> # another computer, with the same login name

New versions of Forgejo 17 come by `podman auto-update`. For a new main version, change the tag in
`deploy/forgejo.container` and run `install` again.

License: GPL-2.0-or-later.
