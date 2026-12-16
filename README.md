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

## opencode offline fallback

When web search fails, opencode falls back to Kiwix ZIM archives in `~/zim` (rules in `opencode/.config/opencode/offline.md`). One-time setup per machine:

```sh
uv tool install openzim-mcp
mkdir -p ~/zim   # put .zim files from library.kiwix.org here
```

## not tracked

`opencode/.config/opencode/service.json` holds a password and is gitignored.
