# dotfiles

macOS and Arch Linux (Hyprland) configs, managed with [GNU Stow](https://www.gnu.org/software/stow/).
Each folder is a package that mirrors `$HOME`.

## install

```sh
# macOS
brew install stow
# Arch
sudo pacman -S stow

git clone https://github.com/Maaboudoufu/dotfiles ~/.dotfiles
cd ~/.dotfiles
stow -t ~ */        # everything
stow -t ~ ghostty   # or one package
```

Move any existing config out of the way first, or stow will refuse to overwrite it.

## packages

- **macOS**: `aerospace`, `autoraise`, `borders`, `cmux`, `ghostty`, `sketchybar`, `spotify-player`, `ticker`
- **Arch / Hyprland**: `hypr`, `kitty`, `wofi`, `qt6ct`, `xsettingsd`, `nwg-look`, `htop`, `autostart`, `bash`
- **Shared**: `btop`, `fastfetch`, `git`, `nvim`, `opencode`, `zsh`

## ghostty looks

Switch in `ghostty/.config/ghostty/config`:

```
config-file = looks/black       # transparent black
config-file = looks/catppuccin  # catppuccin mocha glass
```

## fastfetch logo

Animated ghostty ghost by default. For a spinning NixOS logo on one machine:

```sh
echo 'FF_LOGO=nixos' >> ~/.zshrc.local   # untracked, per-machine
```

Regenerate the NixOS frames with `node fastfetch/.config/fastfetch/logo/nixos-gen.js`.

## agent memory

Claude Code and opencode share one memory, [agentmemory](https://github.com/rohitg00/agentmemory). Each starts its server if needed: Claude Code from a `SessionStart` hook in `settings.json`, opencode from `opencode/.config/opencode/plugins/agentmemory`. One-time setup per machine:

```sh
npm install -g @agentmemory/agentmemory
mkdir -p ~/.agentmemory
printf 'EMBEDDING_PROVIDER=local\nAGENTMEMORY_INJECT_CONTEXT=true\n' > ~/.agentmemory/.env   # on-device search, memories at session start
```

Browse or delete memories at <http://localhost:3113>.

## not tracked

`opencode/.config/opencode/service.json` holds a password and is gitignored.
