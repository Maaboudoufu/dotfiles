#!/bin/bash
# Left click opens the settings pane, any other click toggles Wi-Fi. macOS 27
# draws the menu bar in one window, so the native menu cannot be clicked by name.

if [[ $BUTTON == "left" ]]; then
  open "x-apple.systempreferences:com.apple.wifi-settings-extension"
  exit
fi

WIFI_PORT=$(networksetup -listallhardwareports | awk '/Hardware Port: Wi-Fi/{getline; print $2}')
if [[ $(networksetup -getairportpower "$WIFI_PORT") == *": On" ]]; then
  networksetup -setairportpower "$WIFI_PORT" off
else
  networksetup -setairportpower "$WIFI_PORT" on
fi
