# icloud-dotfiles

Having been burned a few times by different dotfiles strategies, I decided to
just roll my own. Feel free to copy this if you're so inclined.

The basic gist of this:

1. Store dotfiles in iCloud Drive
2. Store private dotfiles (aliases, the Claude Code seed) in a separate iCloud
   Drive folder, `dotfiles-private`, outside this repository
3. Have a script that symlinks iCloud drive & dotfiles to my home directory and
    installs (or updates) the programs I use, such that it can be re-run gracefully

## Setup

### 1. Fetch the dotfiles and throw them in iCloud Drive

Fork this repo and clone it into your iCloud Drive as "dotfiles" like so:

```
$ git clone https://github.com/fbartho/icloud-dotfiles.git "~/Library/Mobile Documents/com~apple~CloudDocs/dotfiles"
```

### 2. Create the private folder

Create `~/Library/Mobile Documents/com~apple~CloudDocs/dotfiles-private`, beside `dotfiles`. The shells source these files from it when they exist, and start without them otherwise:

| File | Read by |
|---|---|
| `agentic_aliases.{sh,fish,nu}` | `.aliases.sh`, `.aliases.fish`, `.aliases.nu`, `bin/claude-cliproxy` |
| `work_aliases.{sh,fish,nu}` | `.aliases.sh`, `.aliases.fish`, `.aliases.nu` |
| `other_aliases.{sh,fish}` | `.aliases.sh` (interactive shells only), `.aliases.fish` |
| `claude-seed/`, `seed-claude` | `setup-new-mac` |

The folder is plain iCloud Drive: Apple can read it. Keep credentials out of it.

### Keys: `secure.dmg`

`secure.dmg`, an encrypted disk image in the `dotfiles` folder (gitignored, volume `secure-dotfiles`), holds the GPG key pair (`keybase-pgp.private`, `keybase-pgp.public`) and the SSH key (`id_rsa`, `id_rsa.pub`). It is a setup source only: nothing keeps it mounted and it is not a login item. `bin/setup-secure-keys`, run by `setup-new-mac`, skips when the GPG secret key and `~/.ssh/id_rsa` are both present; otherwise it attaches the image read-only and hidden from Finder, imports the GPG key with ultimate trust, copies the SSH key into `~/.ssh` without overwriting an existing one, points `gpg-agent` at `pinentry-mac`, and detaches the image. macOS asks for the image's password unless the login keychain holds it.

### 3. Run the setup script

Now, run the initial setup script (which you can review
[here](https://github.com/fbartho/icloud-dotfiles/blob/master/bin/setup-new-mac)):

```
$ ~/Library/Mobile\ Documents/com~apple~CloudDocs/dotfiles/bin/setup-new-mac
```

In my case, this sets up my symlinks, installs or updates Homebrew and `Brewfile.basics` (formulae, casks, and Mac App Store apps), writes my macOS preferences, installs Rust and my global cargo and uv tools, installs nvm and Node with my global npm packages, installs Claude Code and the Herdr app, copies the GPG and SSH keys from `secure.dmg` when they are missing, and seeds `~/.claude/` from `dotfiles-private` when iCloud Drive has delivered it. Every step checks before acting, so it is safe to re-run.

What it installs is listed in these files:

| File | Installed by |
|---|---|
| `Brewfile.basics` | `brew bundle install` |
| `Brewfile.globals` (cargo and uv tools) | `brew bundle install`, after `bin/setup-rust` |
| `config/rust/rust-toolchain.toml` (toolchain, components, targets) | `bin/setup-rust` |
| `sccache`, from the `main` branch of `mozilla/sccache` | `bin/setup-rust`, when no `sccache` is installed |
| `config/nvm/default-packages` (global npm packages) | `bin/setup-node`, through nvm |
| macOS preferences | `bin/setup-macos-defaults` |
| Herdr app and herdr-core (Herdr's official installer) | `bin/setup-herdr` |
| GPG key (also the git signing key) and SSH key, from `secure.dmg` | `bin/setup-secure-keys` |
| Claude Code seed settings (`dotfiles-private/claude-seed/`) | `dotfiles-private/seed-claude` |

`setup-rust`, `setup-node`, `setup-herdr`, `setup-secure-keys`, `setup-macos-defaults`, and `dotfiles-private/seed-claude` also run on their own and take `--dry-run`. `brew bundle check --verbose --file=<Brewfile>` reports what a Brewfile would change.

### Before setup-new-mac: Apple Account and iCloud

Apple Account sign-in, iCloud services, iMessage, and Find My can only be set in System Settings and the apps themselves; no script turns them on. Do these in order on a new Mac:

1. In Setup Assistant, sign in with your Apple Account.
2. In System Settings > your name > iCloud, turn on iCloud Drive and leave Desktop & Documents Folders off. Turn Photos off. Leave the other iCloud services off unless you want them.
3. In the same iCloud pane, turn on Find My Mac. It needs Location Services, in Privacy & Security.
4. Wait for iCloud Drive to download `dotfiles` and `dotfiles-private`, then in Finder right-click each in iCloud Drive and choose Keep Downloaded, since launchd and the setup scripts read these files directly. On the first Mac, clone the repository there as in step 1 above.
5. In Messages > Settings > iMessage, sign in.
6. In the App Store, sign in. `brew bundle` installs the Mac App Store apps through `mas`, which cannot sign in on its own.
7. Run `setup-new-mac`. Approve the Command Line Tools, `sudo`, and Terminal's iCloud Drive access prompts.

### After setup-new-mac

1. If `setup-new-mac` did not find `dotfiles-private`, run `~/.icloud-drive/dotfiles-private/seed-claude` once iCloud Drive delivers it. It copies the Claude Code seed, `settings.json` and `CLAUDE.md`, into `~/.claude/` where none exists; `dotfiles-private/claude-seed/README.md` explains refreshing the seed.
2. Add the Dvorak input source in System Settings > Keyboard > Input Sources.
3. Run `install-launchd` to review the launchd jobs, then `install-launchd --install`. The `com.fbartho.daily` job runs only the daily commands this machine lists in `~/.config/daily/commands`, one name per line (untracked); list `claude-changelog` on any machine that runs the vault's `start-day` skill.
4. If `setup-secure-keys` imported the GPG key, sign once from a terminal while at the screen (`echo test | gpg --clearsign >/dev/null`), enter the passphrase, and tick "Save in Keychain" in the `pinentry-mac` dialog, so later git signatures do not prompt.
5. Optional: exclude `~/Code` from Spotlight indexing, so it does not index source and build output. Add `~/Code` (the + button, or drag the folder in) in System Settings > Spotlight > Search Privacy; this cannot be scripted without root. Run `tmutil addexclusion ~/Code` to exclude it from Time Machine too; it needs no password and persists if Time Machine is turned on later.
6. Log out and back in, so the keyboard and trackpad preferences apply.

### Daily commands

A daily command is a name in `known` and a branch in `run_command` in `launchd/libexec/com.fbartho.daily`. To add one, add both, run `install-launchd --install` on each machine to copy the script, and list the name in `~/.config/daily/commands` on the machines that should run it. The job logs each command it skips to `~/Library/Logs/daily.log`. `claude update` runs under a time limit of `CLAUDE_UPDATE_TIMEOUT` seconds (default 600); `tests/daily-claude-update.sh` tests the update step with stubbed `claude` and `gh`.

| Command | Does |
|---|---|
| `claude-changelog` | Runs `claude update`, then stores Claude Code release notes from the last 14 days in `~/.local/state/ebrain/claude-changelog/` for `start-day` |

### CLIProxyAPI endpoint

`cliproxy studio` or `cliproxy local` points Claude sessions launched afterward from the current shell (zsh, bash, fish, or nushell) at the Mac Studio's CLIProxyAPI or at EasyCLIProxyAPI on this machine; `cliproxy status` prints the current URL and whether it answers. The URLs live in `config/cliproxy/endpoints`.

### Pruning merged remote branches

`git prune-merged-remote --prefix fb/` lists the branches on `origin` already merged into `origin/main`, grouped by prefix, plus squash-merged branches whose tip is a merged pull request's head (when `gh` is logged in), leaving out `main`, `master`, `release/*`, `deploy*`, `--keep` globs and `prune-merged-remote.keep` config globs (`git config --add prune-merged-remote.keep 'voice-agent/*'`), and open pull request heads (when `gh` is logged in). It deletes nothing until given `--delete`, which removes them from the remote, then their local branches with `git branch -d`. `--help` lists the options; `tests/git-prune-merged-remote.sh` tests it.

### Copying the Dock from another Mac

The Dock layout is not tracked. To copy it once, run `copy-dock` on the Mac whose Dock you want, naming the other Mac as an `ssh` host:

```
copy-dock --dry-run <target>
copy-dock <target>
```

`--dry-run` lists the entries that point at apps or folders missing on the target; install those first, or the copy leaves them out. The copy drops each entry's bookmark data so the target resolves it by path, saves the target's previous Dock preferences to `~/dock-backup-<timestamp>.plist` there, imports the layout, and restarts the Dock. To restore, on the target:

```
defaults import com.apple.dock ~/dock-backup-<timestamp>.plist && killall Dock
```

### Not covered

- VS Code and Zed extensions come from each editor's settings sync.
- Projects install their own pinned toolchains, Node versions, and Bun versions.

## Pre-commit hook

`repo-hooks/pre-commit.sh` runs ShellCheck on the staged content of every staged `*.sh` file. The global `git-hooks/pre-commit` shim delegates to it once it is linked as this repository's local hook, from the main checkout:

```
cd ~/.icloud-drive/dotfiles && ln -s "$PWD/repo-hooks/pre-commit.sh" "$(git rev-parse --git-common-dir)/hooks/pre-commit"
```
