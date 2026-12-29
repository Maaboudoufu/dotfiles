# AeroSpace setup — Hyprland-style, mac-native

Tiling-WM config for macOS ([AeroSpace](https://github.com/nikitabobko/AeroSpace)) built to mirror
**Hyprland's default keybinds *and* default look**, adapted to Mac conventions: **vim `hjkl`**
window navigation, Hyprland's stock gaps and smart-gaps behavior, cursor warp on focus,
Hyprland-like dwindle insertion, and macOS-level tweaks so tiles *snap* instead of drifting.

- **Config file:** `~/.config/aerospace/aerospace.toml`
- **Config version:** `2`
- **Main modifier:** `⌥` **Option** (this is our "SUPER")

---

## Why Option (⌥) instead of Command (⌘)?

Hyprland's main modifier is **SUPER** (the Meta/Windows key), which macOS has no exact
equivalent for. Mapping it to **⌘** would make AeroSpace globally hijack `⌘C`/`⌘V`
(copy-paste), `⌘Q` (quit), `⌘⇧3-5` (screenshots) and `⌘1-9` — breaking core macOS
shortcuts. **Option (`alt`)** is AeroSpace's own default and stays out of the way.

> Trade-off: because `⌥` is the modifier, `⌥`+letter special-character input (ç, ∆, …) is
> consumed by hotkeys. Arrow keys are intentionally left unbound so `⌥←`/`⌥→`
> word-navigation still works in text fields.

---

## Keybindings

### Main mode (`⌥` = Super)

| Keys | Action | Hyprland origin |
|------|--------|-----------------|
| `⌥ Enter` | Open terminal (Terminal.app) | `SUPER+Q` → terminal *(moved to Enter, i3/sway-style)* |
| `⌥ Q` | Close / quit window (quits app if last window) | `SUPER+C` → killactive *(moved to Q, mac ⌘Q-style)* |
| `⌥ M` | Reload AeroSpace config | `SUPER+M` → exit *(no mac analog)* |
| `⌥ E` | Open Finder | `SUPER+E` → file manager |
| `⌥ V` | Toggle floating / tiling | `SUPER+V` → togglefloating |
| `⌥ R` | App launcher (Raycast) | `SUPER+R` → menu |
| `⌥ P` | Toggle tiles / accordion layout | `SUPER+P` → pseudo *(no analog)* |
| `⌥ /` | Toggle split orientation | `SUPER+J` → togglesplit |
| `⌥ H / J / K / L` | **Focus** left / down / up / right — crosses monitor edges, never wraps | `SUPER`+arrows → movefocus *(now vim)* |
| `⌥⇧ H / J / K / L` | **Move window** left / down / up / right — crosses monitors too | *(extra — Hyprland moved via mouse)* |
| `⌥ 1`…`9`, `⌥ 0` | Switch to workspace 1…9, 10 | `SUPER`+[0-9] |
| `⌥⇧ 1`…`9`, `⌥⇧ 0` | Move window to workspace 1…10 (and follow) | `SUPER+SHIFT`+[0-9] |
| `⌥ S` | Toggle to/from scratchpad workspace `S` | `SUPER+S` → special workspace |
| `⌥⇧ S` | Send window to workspace `S` | `SUPER+SHIFT+S` |
| `⌥ Tab` | Previous workspace (back-and-forth) | *(replaces `SUPER`+scroll cycling)* |
| `⌥⇧ Tab` | Move current workspace to next monitor | *(extra)* |
| `⌥⇧ R` | Enter **resize mode** | *(replaces `SUPER`+right-mouse-drag)* |

> `⌥C` is intentionally **unbound / free** (was terminal, then close — both relocated).
> A fullscreen toggle is available but commented out: uncomment `# alt-f = 'fullscreen'`.

### Resize mode (enter with `⌥⇧R`, leave with `Esc`/`Enter`)

| Key | Action |
|-----|--------|
| `H` / `L` | Width −50 / +50 |
| `K` / `J` | Height −50 / +50 |
| `-` / `=` | Smart shrink / grow (−50 / +50) |
| `Enter` / `Esc` | Back to main mode |

---

## The Hyprland look — gaps, border, rounding

What Hyprland actually ships out of the box, and where each piece lands here:

| Hyprland default | Meaning | Ported as |
|------------------|---------|-----------|
| `gaps_in = 5` | per window edge → **10 px between windows** | `[gaps] inner.* = 10` |
| `gaps_out = 20` | 20 px window ↔ screen edge | `[gaps] outer.* = 20` |
| `col.active_border` / `col.inactive_border` | colored focus border | `borders` (JankyBorders), see below |
| `rounding = 10` | rounded corners | **free** — macOS already rounds corners (~10 pt) |
| `drop_shadow = true` | window shadows | **free** — macOS native |
| `smart_gaps` | no gap when only 1 window on a workspace | `smart-gaps.sh`, see below — not native to AeroSpace |

Gaps live in `aerospace.toml` under `[gaps]` and apply on `aerospace reload-config`.

### Smart gaps (single window fills the screen)

AeroSpace has no native "zero gap for a lone window" option (the maintainer
[declined it](https://github.com/nikitabobko/AeroSpace/discussions/1009)). `smart-gaps.sh`
works around this the way [pkwsz/aerospace-dynamic-gaps](https://github.com/pkwsz/aerospace-dynamic-gaps)
does: count windows on the focused workspace, rewrite the `outer.*` values in
`aerospace.toml` to `0` (or back to `20`), and `aerospace reload-config`. Hooked into
`on-focus-changed`, since that fires on switch, open, and close.

- **Known limitation:** a transient popup/panel counts as a second window, so it
  can briefly restore the gap before settling back.
- **Upgrade path:** delete `smart-gaps.sh` and its `on-focus-changed` entry if
  AeroSpace ever ships this natively.

### Focused-window border — JankyBorders

Previously configured but never actually installed (`brew install borders`
was never run — no tap, no binary), so it was removed. Now actually
installed — but managed outside of AeroSpace, as its own `brew services`
launchd agent (`homebrew.mxcl.borders`), reading `~/.config/borders/bordersrc`
(Rosé Pine Moon, matching SketchyBar's theme). AeroSpace's
`after-startup-command` is *not* used for this — starting `borders` again
from there would just fight the service over args, since a second invocation
updates the already-running instance's config instead of starting a new one.

`active_color` and `inactive_color` are set to the same value on purpose —
no color change on focus loss, every window stays the same border color.

Two other things that look like "less colored when unfocused" but aren't
borders:
- Ghostty's own `unfocused-split-opacity` setting used to dim its unfocused
  windows — unrelated to AeroSpace/borders. Removed from
  `~/.config/ghostty/config`.
- macOS's native traffic-light dots and title bar dim on any inactive window
  system-wide — that's AppKit, not overridable from app config.

### ⌥Space → Spotlight — tried, reverted

Briefly reassigned macOS's "Show Spotlight search" shortcut from ⌘Space to
⌥Space (see changelog entry 12) after confirming AeroSpace itself can't do it:
macOS blocks synthetic keystrokes/CGEvents from triggering **symbolic
hotkeys** like Spotlight, so no `exec-and-forget` command can open it — only a
real hardware keypress works. Reverted per request (entry 13); ⌘Space opens
Spotlight again, unchanged from stock macOS.

---

## The Hyprland feel — snappiness & focus behavior

### Cursor warps to the focused window

Hyprland warps the pointer to whatever you focus (`cursor:no_warps = false` is its default).
Ported in the toml as:

```toml
on-focus-changed = ['move-mouse window-lazy-center']
```

`lazy` = the mouse only jumps when it isn't already inside the newly focused window, so
clicking a window never yanks the cursor.

### Focus crosses monitors, never wraps

`⌥hjkl` runs `focus --boundaries all-monitors-outer-frame --boundaries-action stop`,
matching `movefocus`: keep pressing `⌥L` and focus walks onto the next monitor, then stops
at the outermost edge — no wrapping back around the workspace. `⌥⇧hjkl` moves windows
across monitor edges the same way.

### No drift — macOS window animations off (applied, reversible)

AeroSpace itself doesn't animate; **macOS** plays its own window animation when a window is
repositioned, so tiles *drift* into place instead of *snapping*. Fixed system-wide:

```sh
# Windows snap instantly instead of animating (the main fix):
defaults write -g NSAutomaticWindowAnimationsEnabled -bool false

# Ctrl+Cmd-drag a window from anywhere to move it (Hyprland Super-drag feel):
defaults write -g NSWindowShouldDragOnGesture -bool true
```

- Takes effect for apps launched **after** the change → relaunch apps or log out/in.
- **Undo:** `defaults delete -g NSAutomaticWindowAnimationsEnabled` (and/or
  `NSWindowShouldDragOnGesture`), then log out/in.

### Focus follows mouse — deliberately not ported

Hyprland focuses whatever the pointer hovers (`follow_mouse = 1`). AeroSpace has no native
focus-follows-mouse, and macOS's overlapping floating windows, menus and dialogs make
hover-focus janky in practice. If you want it anyway, the usual companion daemon is
[AutoRaise](https://github.com/sbmpost/AutoRaise) (third-party, not in homebrew-core, needs
the Accessibility permission). The cursor-warp above covers the keyboard-driven half of that
loop.

### Dwindle/BSP insertion — approximated with a callback

AeroSpace is i3-like and normally adds each new window to the focused
container. On a wide display, three windows therefore become three equal
columns. Hyprland's `dwindle` layout is a binary tree: the third window splits
the second window's area, producing one half-width window on the left and two
quarter-area windows stacked on the right.

`dwindle-new-window.sh` bridges that difference. `on-window-detected` passes it
the new window ID; for the third and later tiled windows, it uses `join-with`
against the previous sibling. AeroSpace's opposite-orientation normalization
then produces the alternating horizontal/vertical tree:

```text
h_tiles                  h_tiles
├── window 1             ├── window 1
├── window 2      ->     └── v_tiles
└── window 3                 ├── window 2
                             └── window 3
```

- The first two windows are normalized to a side-by-side 50/50 split.
- Floating windows and dialogs are ignored.
- Closing a window collapses the now-single-child container through AeroSpace's
  existing normalization.
- This mirrors sequential dwindle insertion, but it is a callback workaround,
  not a native dynamic layout. Complex moves may still require `⌥/` to adjust
  a container's orientation or `join-with` from the CLI.

---

## Not ported from Hyprland (no macOS/AeroSpace equivalent)

| Hyprland default | Why | Substitute here |
|------------------|-----|-----------------|
| `SUPER` + mouse move/resize | macOS has no config mouse-drag bind | `⌥⇧hjkl` move · `⌥⇧R` resize mode · `Ctrl+Cmd`-drag (see tweaks) |
| `SUPER` + scroll to cycle workspaces | no mouse-scroll bind in AeroSpace | `⌥Tab` |
| `follow_mouse = 1` (focus follows mouse) | not supported by AeroSpace | cursor warp on focus · optional [AutoRaise](https://github.com/sbmpost/AutoRaise) |
| Animations (window pop-in, workspace slide) | a macOS WM can't drive compositor animations | macOS drift disabled instead — snap beats drift |
| Media / brightness `XF86*` keys | macOS handles these natively | — |

---

## Applied system settings (recap)

> A prior pass claimed the three settings below were "verified active." They weren't —
> `defaults read` showed none of them actually set. Re-applied for real this time; each was
> re-checked with `defaults read` immediately after writing.

- ✅ `NSAutomaticWindowAnimationsEnabled = false`, `NSWindowShouldDragOnGesture = true`.
- ✅ **"Displays have separate Spaces" off** (`com.apple.spaces spans-displays = true`) —
  [AeroSpace's official guide](https://github.com/nikitabobko/AeroSpace/blob/main/docs/guide.adoc)
  recommends this against real multi-monitor bugs it causes (focus loss, performance).
  After **one logout**, the fourth Mission Control toggle should be **unchecked**.
- ✅ **"Group windows by application" on** (`com.apple.dock expose-group-apps = true`) — also
  from AeroSpace's official guide: Mission Control otherwise shrinks windows oddly when
  AeroSpace stacks many into a corner.

### If new windows still don't join the tiling layout

Not a config problem — check these three:

1. **Restart AeroSpace after `brew upgrade`.** The old server keeps running but macOS stops
   it from seeing newly launched apps, so their windows float over the tiles
   ([#2492](https://github.com/nikitabobko/AeroSpace/issues/2492)). `aerospace --version`
   warns when client and server versions differ. Fix:
   `osascript -e 'quit app "AeroSpace"'; sleep 2; open -a AeroSpace`
2. **Accessibility permission.** AeroSpace moves/resizes windows entirely through the
   macOS Accessibility API. Without it granted, AeroSpace runs, hotkeys fire, workspaces
   switch — but no window ever actually moves. Check **System Settings → Privacy &
   Security → Accessibility** and confirm AeroSpace is listed and enabled.
3. **Log out once** after the `spans-displays`/`expose-group-apps` changes above — both
   need it to take effect, not just a config reload.

## Optional, for the full empty-desktop look (not applied)

Both are currently visible on this machine — flip them if you want tiles-on-wallpaper and
nothing else, like stock Hyprland:

```sh
# Auto-hide the Dock (Hyprland has no dock):
defaults write com.apple.dock autohide -bool true && killall Dock
```

- **Menu bar:** System Settings → Control Center → "Automatically hide and show the menu
  bar" → **Always**.
- **Reduce Motion** (System Settings → Accessibility → Display): lower payoff since
  AeroSpace sidesteps macOS Spaces.

---

## Useful commands

```sh
aerospace reload-config              # apply config changes to the running WM
aerospace reload-config --dry-run    # validate config without applying (WM must be running)
open -a AeroSpace                    # launch AeroSpace
aerospace list-windows --workspace focused   # what smart-gaps.sh counts
```

---

## Changelog — everything done in this setup

1. **Created `aerospace.toml`** porting Hyprland's default keybinds, with `⌥` (Option) as
   SUPER and **vim `hjkl`** for window focus (`⌥⇧hjkl` to move). Terminal→Terminal.app,
   file manager→Finder, launcher→Raycast. Added a resize mode and a scratchpad-style `S`
   workspace; documented what couldn't be ported.
2. **Migrated to `config-version = 2`** and declared `persistent-workspaces = ['1'…'10','S']`
   (v2 stopped inferring workspaces from bindings) — cleared the migration warning.
3. **Rebound close/quit to `⌥Q`** (mac `⌘Q`-style), off `⌥C`.
4. **Moved terminal to `⌥Enter`** (i3/sway-style); freed `⌥C`.
5. **Snappiness:** disabled macOS window animations
   (`NSAutomaticWindowAnimationsEnabled=false`) and enabled drag-to-move
   (`NSWindowShouldDragOnGesture=true`).
6. ~~**Installed & enabled JankyBorders** (`brew install borders`, v1.9.0) with a
   Hyprland-ish cyan focused-window border, auto-starting via `after-startup-command`.~~
   **Correction (see entry 8): this was never actually installed.** `brew install
   borders` was never run — no tap, no binary — so `after-startup-command` silently
   failed every startup and no border ever rendered.
7. **Matched Hyprland's default look & focus behavior exactly** (the *"still doesn't feel
   like Hyprland"* pass): gaps raised from a conservative 6/12 to Hyprland's true defaults
   (inner **10** = 2 × `gaps_in 5`, outer **20** = `gaps_out`); border changed from flat
   cyan 4 px to the stock **cyan→green 45° gradient** (`rgba(33ccffee)→rgba(00ff99ee)`,
   inactive `rgba(595959aa)`, 2 px, `hidpi=on`); added **cursor warp** on focus
   (`on-focus-changed → move-mouse window-lazy-center` ≙ `cursor:no_warps = false`);
   `⌥hjkl` focus and `⌥⇧hjkl` move now **cross monitor edges and never wrap**
   (`--boundaries all-monitors-outer-frame --boundaries-action stop`, = movefocus
   semantics); documented focus-follows-mouse and dwindle auto-split as not portable.
8. **Removed JankyBorders entirely** — dropped `after-startup-command` from the toml and
   the border section from this README. No replacement border; plain macOS window look.
9. **Fixed the actual auto-tiling/multi-monitor bug.** Entries 5 and 7 above claimed
   `NSAutomaticWindowAnimationsEnabled`, `NSWindowShouldDragOnGesture`, and
   `spans-displays` were set and "verified active" — `defaults read` showed **none** of
   them actually were. Re-applied all three for real, plus added
   `com.apple.dock expose-group-apps = true` (AeroSpace's other official Mission Control
   recommendation). **A logout is required** for `spans-displays`/`expose-group-apps` to
   take effect. Also documented the Accessibility-permission requirement, since AeroSpace
   structurally cannot move/tile any window without it.
10. **Added Hyprland-style smart gaps** (`smart-gaps.sh`, hooked into `on-focus-changed`):
    zero outer gap when a workspace has one window. Not native to AeroSpace (maintainer
    declined it), so it rewrites `[gaps].outer.*` in the live toml and reloads — same
    mechanism as the community's `aerospace-dynamic-gaps` project. Known limitation:
    transient popups can briefly retrigger it.
11. **Tightened gaps twice on request**: inner/outer 10/20 → 6/10 → 4/6.
    `smart-gaps.sh`'s `OUTER_FULL` kept in sync each time.
12. **⌥Space → Spotlight, the hard way.** Tried `exec-and-forget osascript ... keystroke
    space using {command down}` (AppleScript reported success, nothing opened) and
    `exec-and-forget open -a Spotlight` (no-ops on an already-running background agent) —
    both ruled out by testing through `aerospace trigger-binding` directly. Root cause:
    macOS blocks synthetic events from triggering symbolic hotkeys. Fix: reassigned the
    actual "Show Spotlight search" shortcut to ⌥Space via `PlistBuddy` on
    `com.apple.symbolichotkeys.plist` (id 64, modifier mask 1048576→524288) +
    `killall SystemUIServer`, and made sure AeroSpace does **not** also bind `alt-space`
    (would swallow the key first). ⌘Space no longer opens Spotlight as a result.
13. **Reverted entry 12** — turned out not needed. Set id 64's modifier back to
    `1048576` (⌘) via the same `PlistBuddy` command, `killall SystemUIServer`, removed
    the dead `alt-space`-related comment block from the toml. ⌘Space opens Spotlight
    again; AeroSpace has no Spotlight binding at all now.
14. **Added Hyprland-like dwindle insertion.** AeroSpace has no native dynamic/BSP
    layout, so `on-window-detected` now runs `dwindle-new-window.sh`. The helper keeps
    windows one and two side-by-side, then uses `join-with` on each later tiled window
    to build alternating nested containers. Verified live with three windows as
    `h_tiles [window 1, v_tiles [window 2, window 3]]`; floating dialogs are ignored.

Each config change was validated with `aerospace reload-config --dry-run` (exit 0, no warnings).
