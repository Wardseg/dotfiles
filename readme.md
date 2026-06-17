# DotFiles setup

> Dotfiles setup uses Stow

Stow os a symlink manager. Instead of copying the files to their real location, it creates symlinks from $HOME pointing back into your repo.

```bash

~/.bashrc -> ~/.dotfiles/bash/.bashrc
~/.config/staship.toml -> ~/.dotfiles/starship/.config./starship.toml

```

The key insight is the directory structure inside each package mirrors `$CODE`. If a file lives at `~/.config/gh/config.yml`, then in the repo it sits at `gh/.config/gh/config.yml` - Stow figures out the rest.

## Step by step guide

### Step 1 - get the repo onto your machine

Clone the repo:

```bash
gh repo clone wardseg/dotfiles ~/.dotfiles
```

### Step 2 - move your existing configs into the repo

This is the important part. Right now you have real files at `~./bashrc`, `~/.config/starship.toml` etc. Before Stow can create symlinks, the real files need to move into the repo. Otherwise Stow will refuse because something already exists at that path.

### Step 3 - commit what you have

```bash
cd ~/.dotfiles
git add -A
git commit -m "feat: initial dotfiles"
gh repo create dotfiles --public --source=. --remote=origin --push
```

### Step 4 - run the installer

```bash
cd ~/.dotfiles
./scripts/install.sh
```

The installer does two things: installs missing tools (eza, bat, fzf, ble.sh, starship), then runs `stow` for each package. After it runs, `~/.bashrc` is actually editing the repo file directly - so it's always in sync.

### Step 5 - verify

```bash
ls -la ~ | grep bashrc
# should show: .bashrc -> .dotfiles/bash/.bashrc

source ~/.bashrc
```

## Guide on a brand new machine

```bash
gh repo clone wardseg/dotfiles ~/.dotfiles
cd ~/.dotfiles
./scripts/install.sh
```

That's the whole thing, one clone, one script, fully setup
