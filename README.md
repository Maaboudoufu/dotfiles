# dotfiles

macOS configs, managed with [GNU Stow](https://www.gnu.org/software/stow/).
Each folder is a package that mirrors `$HOME`.

## install

```sh
brew install stow
git clone https://github.com/Maaboudoufu/dotfiles ~/.dotfiles
cd ~/.dotfiles
stow -t ~ */        # everything
stow -t ~ ghostty   # or one package
```

Move any existing config out of the way first, or stow will refuse to overwrite it.

## ghostty looks

Switch in `ghostty/.config/ghostty/config`:

```
config-file = looks/black       # transparent black
config-file = looks/catppuccin  # catppuccin mocha glass
```

## not tracked

`opencode/.config/opencode/service.json` holds a password and is gitignored.
