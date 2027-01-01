#!/bin/bash
export RELPATH=$(dirname $0)/../..
source $RELPATH/lib/log_handler.sh

# Set without reading the state first: enter and exit run as separate processes, and
# on a quick pass the exit could read "off" before the enter had written "on".
setscroll() {
  sketchybar --set music.title scroll_texts=$1 --set music.subtitle scroll_texts=$1
}

### Only scroll text on mouse hover for better performances

case "$SENDER" in
"mouse.entered")
  setscroll on
  ;;
"mouse.exited")
  setscroll off
  ;;
esac
