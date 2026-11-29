# User configurable overrides for sketchybar-config
# See config-examples/config.sh for the full list of options.

# Only show workspaces that currently have windows (plus whichever one is focused).
HIDE_EMPTY_SPACES=true

# Repo default (180) is narrower than sketchybar's own built-in default (200),
# which left the "q"/"e" (left-of-notch/right-of-notch) items sitting right at
# the notch's edge instead of clear of it. Match sketchybar's own default.
NOTCH_WIDTH=200

# Song title/artist width. Also hardcoded in aerospace/sketchybar-refresh.sh.
MUSIC_INFO_WIDTH=100

# Look: comment both lines out to go back to the built-in rosepine-moon.
COLOR_SCHEME="black"
THEME_FILE_PATH="${BASH_SOURCE[0]%/*}/themes/black.sh"
