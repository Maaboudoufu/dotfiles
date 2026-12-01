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
- **Arch / Hyprland**: `hypr`, `kitty`, `wofi`, `eww`, `gtk-3.0`, `gtk-4.0`, `gtk2`, `qt6ct`, `xsettingsd`, `nwg-displays`, `nwg-look`, `htop`, `autostart`, `bash`
- **Shared**: `btop`, `fastfetch`, `git`, `nvim`, `opencode`, `zsh`

## ghostty looks

Switch in `ghostty/.config/ghostty/config`:

```
config-file = looks/black       # transparent black
config-file = looks/catppuccin  # catppuccin mocha glass
```

## not tracked

`opencode/.config/opencode/service.json` holds a password and is gitignored.
