# dotfiles

macOS and Arch Linux (Hyprland) configs, managed with [GNU Stow](https://www.gnu.org/software/stow/).
Each folder is a package that mirrors `$HOME`.

## install

```sh
# macOS
brew install stow
# Arch, plus zsh-pure-prompt from the AUR
sudo pacman -S stow zsh zsh-autosuggestions zsh-syntax-highlighting zoxide fastfetch nodejs yazi

git clone https://github.com/Maaboudoufu/dotfiles ~/.dotfiles
cd ~/.dotfiles

# Create these first. Stow links a missing folder as a whole, and apps would then
# write credentials, history and other configs into the repo.
mkdir -p ~/.config
mkdir -p -m 700 ~/.claude ~/.codex
mkdir -p ~/Library/"Application Support"/com.cmuxterm.app   # macOS

# macOS
sh brew-bundle-install.sh   # apps and tools, takes a while
brew install sbmpost/autoraise/autoraise   # focus follows mouse, not in the Brewfile
stow -t ~ aerospace autoraise borders btop claude cmux codex fastfetch ghostty git nvim opencode sketchybar yazi zsh
# Arch: first move ~/.bashrc, ~/.bash_profile and ~/.bash_logout out of the way
stow -t ~ autostart bash btop claude codex fastfetch git gtk-3.0 htop hypr kitty nvim opencode qt6ct wofi xsettingsd yazi zsh
```

Name a single package to install only that one. Stow refuses to overwrite existing files. For an existing Codex config, see CLI privacy below.

## packages

- **macOS**: `aerospace`, `autoraise`, `borders`, `cmux`, `ghostty`, `sketchybar`
- **Arch / Hyprland**: `hypr`, `kitty`, `wofi`, `qt6ct`, `gtk-3.0`, `xsettingsd`, `htop`, `autostart`, `bash`
- **Shared**: `btop`, `claude`, `codex`, `fastfetch`, `git`, `nvim`, `opencode`, `yazi`, `zsh`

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
printf 'EMBEDDING_PROVIDER=local\nAGENTMEMORY_INJECT_CONTEXT=true\nMAX_OBS_PER_SESSION=2000\n' > ~/.agentmemory/.env   # on-device search, memories at session start
printf 'AGENTMEMORY_LLM_PROVIDER=agent-sdk\nAGENTMEMORY_ALLOW_AGENT_SDK=true\nANTHROPIC_MODEL=haiku\nUSER=%s\n' "$USER" >> ~/.agentmemory/.env   # optional: summaries and lasting memories
```

The last line sends session logs to Claude Haiku on your Claude subscription and counts toward its limits. `USER` is needed on macOS: agentmemory does not pass it on, and without it Claude cannot find its login in the Keychain.

Claude only sees recalled memories in opencode 2.7.0 or later, so the Brewfile uses opencode's own tap. Homebrew's `opencode` can lag behind.

Browse or delete memories at <http://localhost:3113>.

## opencode pets

`opencode/.config/opencode/plugins/pets` shows an animated pet, bottom left on the home screen and above the prompt in a chat: Clawd for Claude models, Codex's Byte for OpenAI models. Clawd works as is. Byte is OpenAI's artwork, so build his image once per machine (needs [uv](https://docs.astral.sh/uv/)):

```sh
curl -fsSL https://persistent.oaistatic.com/codex/pets/v1/codex-spritesheet-v4.webp | uv run --no-project --with pillow python -c '
import io, sys
from PIL import Image
sheet = Image.open(io.BytesIO(sys.stdin.buffer.read())).convert("RGBA")
frames = [(row, col) for row, count in ((0, 4), (7, 4), (4, 5)) for col in range(count)]  # idle, working, done
strip = Image.new("RGBA", (166 * len(frames), 192))
for i, (row, col) in enumerate(frames):
    x, y = col * 192 + 13, row * 208 + 8
    strip.paste(sheet.crop((x, y, x + 166, y + 192)), (i * 166, 0))
strip.putalpha(strip.getchannel("A").point(lambda a: 255 * (a >= 128)))
strip.quantize(128).save(sys.argv[1], optimize=True)
' ~/.config/opencode/plugins/pets/byte.png
```

Restart OpenCode afterwards. Byte is drawn as a real image in terminals with Kitty graphics, such as Ghostty, and as coarse blocks elsewhere.

## not tracked

`opencode/.config/opencode/plugins/pets/byte.png` is not mine to publish, see above.


`opencode/.config/opencode/service.json` holds a password and is gitignored.
