# Black theme: matches ghostty looks/black (black glass, neutral text).
# Grayscale everywhere; color is kept only for real alerts (critical/notice/warn).
if [[ $BAR_TRANSPARENCY == true ]]; then
	TFp=73 # ~45% alpha, same as ghostty background-opacity
	TFs=8C # ~55% alpha, chips sit a step above the bar
else
	TFp=FF TFs=FF
fi

export OVERLAY=0x${TFs}1a1a1a
export MUTED=0x${TFp}5a5a5a
export HIGH_MED=0x${TFs}2a2a2a
export HIGH_HIGH=0x${TFs}3a3a3a
export SUBTLE=0xff8c8c8c
export TEXT=0xffe6e6e6
export CRITICAL=0xffeb6f92
export NOTICE=0xfff6c177
export WARN=0xffea9a97
export SELECT=$TEXT
export GLOW=$SUBTLE
export ACTIVE=$TEXT

export BAR_COLOR=0x${TFp}000000
export BORDER_COLOR=0x1AFFFFFF

export ICON_COLOR=$TEXT
export LABEL_COLOR=$TEXT

export POPUP_BACKGROUND_COLOR=0x${TFs}111111
export POPUP_BORDER_COLOR=$BORDER_COLOR

export SHADOW_COLOR=0x50000000
