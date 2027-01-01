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
mkdir -p -m 700 ~/.claude ~/.codex   # keep credentials and history outside the repo
stow -t ~ */        # everything
stow -t ~ ghostty   # or one package
```

Stow refuses to overwrite existing files. For an existing Codex config, see CLI privacy below.

## packages

- **macOS**: `aerospace`, `autoraise`, `borders`, `cmux`, `ghostty`, `sketchybar`
- **Arch / Hyprland**: `hypr`, `kitty`, `wofi`, `qt6ct`, `xsettingsd`, `nwg-look`, `htop`, `autostart`, `bash`
- **Shared**: `btop`, `claude`, `codex`, `fastfetch`, `git`, `nvim`, `opencode`, `zsh`

## CLI privacy

On a fresh machine, `stow --no-folding -t ~ claude codex` links the configs without
linking the whole state directories. If you already have `~/.codex/config.toml`,
keep it local and merge the privacy settings from `codex/.codex/config.toml`
instead. Codex writes project trust and other machine-specific settings back to
its config, so review any changes before committing.

OpenCode's Claude Agent skips Claude Code's settings file. Run these once per
machine from a separate terminal, outside an active OpenCode session. Changing
service settings stops the server. The service file contains a local password.

```sh
opencode service set env CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC 1
opencode service set env CLAUDE_CODE_ENABLE_TELEMETRY 0
opencode service set env CLAUDE_CODE_ATTRIBUTION_HEADER 0
opencode service set env CLAUDE_CODE_DISABLE_OFFICIAL_MARKETPLACE_AUTOINSTALL 1
opencode service set env CLAUDE_CODE_DISABLE_TERMINAL_TITLE 1
opencode service start
```

Claude Code auto-updates are disabled. Run `claude update` manually.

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
