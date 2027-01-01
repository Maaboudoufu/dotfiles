alias cds='claude --dangerously-skip-permissions'
alias ip='ip -color=auto'
export PATH="$HOME/.local/bin:$PATH"

unalias clear 2>/dev/null

# Machine-specific overrides (untracked), e.g. FF_LOGO=nixos
[[ -r ~/.zshrc.local ]] && source ~/.zshrc.local
# fastfetch logo: ghostty | nixos (files in ~/.config/fastfetch/logo/)
: ${FF_LOGO:=ghostty}

run_fastfetch() {
  (( $+commands[fastfetch] && $+commands[node] )) || return 0
  _ghost_stop
  local out
  local logo=~/.config/fastfetch/logo/$FF_LOGO
  local -a args=(--pipe false)
  # .raw = pre-colored frame (nixos), .ascii = $1/$2 template colored by config.jsonc (ghostty)
  if [[ -r $logo.raw ]]; then args+=(--logo-type file-raw --logo $logo.raw); else args+=(--logo $logo.ascii); fi
  (( COLUMNS < 120 )) && args+=(--logo-position top)
  out=$(fastfetch $args)
  print -r -- "$out"
  _ff_fresh=1
  # Animate the logo until the next command, if nothing scrolled.
  if (( ${#${(f)out}} + 2 < LINES )); then
    node ~/.config/fastfetch/logo/anim.js $FF_LOGO &!
    _ghost_pid=$!
  fi
}

# KILL, not TERM+CONT: a paused animator woken by CONT draws one last frame over the output before node handles the TERM.
_ghost_stop() { [[ -n $_ghost_pid ]] && kill -KILL $_ghost_pid 2>/dev/null; _ghost_pid= _ff_fresh= }
# Pause while a command runs (it may be vim/less etc. drawing over the screen).
_ghost_pause() { _ff_fresh=; [[ -n $_ghost_pid ]] && kill -STOP $_ghost_pid 2>/dev/null }
# After the command: resume if the screen hasn't scrolled (cursor + 3-line prompt still fits), else stop.
_ghost_resume() {
  [[ -n $_ghost_pid ]] || return
  # Just drawn by clear/startup: nothing scrolled, and the terminal is still busy
  # rendering fastfetch, so a cursor query here would time out and leak into the prompt.
  (( _ff_fresh )) && return
  local pos chunk typed
  # Echo off before asking: an instant reply can beat read -s and get printed as ^[[37;1R.
  stty -echo < /dev/tty
  print -n '\e[6n' > /dev/tty
  # Returns as soon as the terminal replies; the long timeout keeps a late reply from leaking into the prompt.
  # Anything typed while the command ran comes first, so read on until the reply itself, and give the rest back.
  while read -rs -t 2 -d R chunk < /dev/tty; do
    pos+=$chunk; [[ $pos == *$'\e['<->\;<-> ]] && break; pos+=R
  done
  stty echo < /dev/tty
  typed=${pos%$'\e['*}; [[ -n $typed ]] && print -rz -- "${typed%$'\n'}"
  pos=${${pos##*\[}%%;*}
  if [[ $pos == <-> ]] && (( pos + 3 <= LINES )); then kill -CONT $_ghost_pid 2>/dev/null; else _ghost_stop; fi
}
preexec_functions+=(_ghost_pause)
precmd_functions+=(_ghost_resume)
zshexit_functions+=(_ghost_stop)

clear() {
  command clear
  run_fastfetch
}

# mkdir + cd (like oh-my-zsh's take)
take() {
  mkdir -p -- "$1" && cd -- "$1"
}

autoload -Uz add-zsh-hook

# Draw immediately; if AeroSpace resizes the window before the first command, redraw at the new size.
# (Replaces the old fixed `sleep 0.2`.)
TRAPWINCH() {
  (( _ff_fresh )) || return
  zle -I 2>/dev/null
  command clear
  run_fastfetch
}

_fastfetch_startup() {
  add-zsh-hook -d precmd _fastfetch_startup
  command clear
  run_fastfetch
}

add-zsh-hook precmd _fastfetch_startup

# History
HISTFILE=~/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt share_history hist_ignore_all_dups hist_ignore_space

# Plugin dir: brew (macOS) or distro packages (Arch: /usr/share/zsh/plugins)
if [[ -d /opt/homebrew/share ]]; then
  _zplug=/opt/homebrew/share
  fpath+=("/opt/homebrew/share/zsh/site-functions")
else
  _zplug=/usr/share/zsh/plugins
fi

# Completion - after fpath, or brew's completions are never found
autoload -Uz compinit && compinit

# Pure prompt (brew: pure / AUR: zsh-pure-prompt)
autoload -U promptinit; promptinit
prompt pure &>/dev/null

# Auto suggestions
[[ -r $_zplug/zsh-autosuggestions/zsh-autosuggestions.zsh ]] && source $_zplug/zsh-autosuggestions/zsh-autosuggestions.zsh

# Syntax highlighting - keep this LAST
[[ -r $_zplug/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]] && source $_zplug/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
unset _zplug

# bun completions
[ -s "$HOME/.bun/_bun" ] && source "$HOME/.bun/_bun"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# Added by LM Studio CLI (lms)
export PATH="$PATH:$HOME/.lmstudio/bin"
# End of LM Studio CLI section


[[ "$TERM_PROGRAM" == "kiro" ]] && . "$(kiro --locate-shell-integration-path zsh)"
export PATH="$HOME/.cargo/bin:$PATH"

function y() {
	local tmp="$(mktemp -t "yazi-cwd.XXXXXX")" cwd
	yazi "$@" --cwd-file="$tmp"
	IFS= read -r -d '' cwd < "$tmp"
	[ -n "$cwd" ] && [ "$cwd" != "$PWD" ] && builtin cd -- "$cwd"
	rm -f -- "$tmp"
}

(( $+commands[zoxide] )) && eval "$(zoxide init zsh)"
