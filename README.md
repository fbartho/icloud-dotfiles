# icloud-dotfiles

Having been burned a few times by different dotfiles strategies, I decided to
just roll my own. Feel free to copy this if you're so inclined.

The basic gist of this:

1. Store dotfiles in iCloud Drive
2. Store secure dotfiles (e.g. environment variables) in an encrypted disk image
   in iCloud Drive
3. Have a script that symlinks iCloud drive & dotfiles to my home directory and
    installs (or updates) the programs I use, such that it can be re-run gracefully

## Setup

### 1. Fetch the dotfiles and throw them in iCloud Drive

Fork this repo and clone it into your iCloud Drive as "dotfiles" like so:

```
$ git clone https://github.com/fbartho/icloud-dotfiles.git "~/Library/Mobile Documents/com~apple~CloudDocs/dotfiles"
```

### 2. Create an encrypted disk image

Create an encrypted disk image named "secure.dmg" with volume label
"secure-dotfiles" and place it inside the "dotfiles" directory.

![screen shot 2016-12-22 at 1 16 00 pm](https://cloud.githubusercontent.com/assets/79303/21435652/eff8ddcc-c848-11e6-9214-e010f718a24f.png)

Once created, open the disk image, and check the box to add the password to your
Keychain.

Next, create any files that need to be stored securely. In my case this was:

```
$ touch /Volumes/secure-dotfiles/.env
$ touch /Volumes/secure-dotfiles/.homebridge-config.json
```

Finally, add the disk image to your login items so that it's always available
while you're logged in:

<img width="668" alt="screen shot 2016-12-22 at 1 18 46 pm" src="https://cloud.githubusercontent.com/assets/79303/21435696/2f2621a8-c849-11e6-991a-cda9edff1c9c.png">

### 3. Run the setup script

Now, run the initial setup script (which you can review
[here](https://github.com/fbartho/icloud-dotfiles/blob/master/bin/setup-new-mac)):

```
$ ~/Library/Mobile\ Documents/com~apple~CloudDocs/dotfiles/bin/setup-new-mac
```

In my case, this sets up my symlinks, installs or updates Homebrew and `Brewfile.basics` (formulae, casks, and Mac App Store apps), writes my macOS preferences, installs Rust and my global cargo and uv tools, installs nvm and Node with my global npm packages, installs Claude Code and the Herdr app, and mounts my encrypted dotfiles, running the setup helper inside them when they are already mounted. Every step checks before acting, so it is safe to re-run.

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
| Claude Code seed settings (`claude-seed/` on the encrypted volume) | `/Volumes/secure-dotfiles/setup-new-mac` |

`setup-rust`, `setup-node`, `setup-herdr`, `setup-macos-defaults`, and the encrypted volume's `setup-new-mac` also run on their own and take `--dry-run`. `brew bundle check --verbose --file=<Brewfile>` reports what a Brewfile would change.

### Before setup-new-mac: Apple Account and iCloud

Apple Account sign-in, iCloud services, iMessage, and Find My can only be set in System Settings and the apps themselves; no script turns them on. Do these in order on a new Mac:

1. In Setup Assistant, sign in with your Apple Account.
2. In System Settings > your name > iCloud, turn on iCloud Drive and leave Desktop & Documents Folders off. Turn Photos off. Leave the other iCloud services off unless you want them.
3. In the same iCloud pane, turn on Find My Mac. It needs Location Services, in Privacy & Security.
4. Wait for iCloud Drive to download `dotfiles`, then in Finder right-click iCloud Drive > `dotfiles` and choose Keep Downloaded, since launchd and the setup scripts read these files directly. On the first Mac, clone the repository there as in step 1 above.
5. In Messages > Settings > iMessage, sign in.
6. In the App Store, sign in. `brew bundle` installs the Mac App Store apps through `mas`, which cannot sign in on its own.
7. Run `setup-new-mac`. Approve the Command Line Tools, `sudo`, and Terminal's iCloud Drive access prompts.

### After setup-new-mac

1. If `setup-new-mac` opened `secure.dmg` rather than finding it mounted, enter its password, then run `/Volumes/secure-dotfiles/setup-new-mac`. It copies the Claude Code seed, `settings.json` and `CLAUDE.md`, into `~/.claude/` where none exists; `claude-seed/README.md` on the volume explains refreshing the seed.
2. Add the Dvorak input source in System Settings > Keyboard > Input Sources.
3. Run `install-launchd` to review the launchd jobs, then `install-launchd --install`. The `com.fbartho.daily` job runs only the daily commands this machine lists in `~/.config/daily/commands`, one name per line (untracked); list `claude-changelog` on any machine that runs the vault's `start-day` skill.
4. Log out and back in, so the keyboard and trackpad preferences apply.

### Daily commands

A daily command is a name in `known` and a branch in `run_command` in `launchd/libexec/com.fbartho.daily`. To add one, add both, run `install-launchd --install` on each machine to copy the script, and list the name in `~/.config/daily/commands` on the machines that should run it. The job logs each command it skips to `~/Library/Logs/daily.log`.

| Command | Does |
|---|---|
| `claude-changelog` | Runs `claude update`, then stores Claude Code release notes from the last 14 days in `~/.local/state/ebrain/claude-changelog/` for `start-day` |

### CLIProxyAPI endpoint

`cliproxy studio` or `cliproxy local` points Claude sessions launched afterward from the current shell (zsh, bash, fish, or nushell) at the Mac Studio's CLIProxyAPI or at EasyCLIProxyAPI on this machine; `cliproxy status` prints the current URL and whether it answers. The URLs live in `config/cliproxy/endpoints`.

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
