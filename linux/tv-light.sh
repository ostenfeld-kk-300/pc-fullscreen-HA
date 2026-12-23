#!/usr/bin/env bash
# Tells Home Assistant when a fullscreen window is active and sound is playing.
CONF="${XDG_CONFIG_HOME:-$HOME/.config}/tv-light.conf"
HA_URL="http://localhost:8123"
WEBHOOK_ID=""
# shellcheck source=/dev/null
[ -r "$CONF" ] && . "$CONF"
if [ -z "$WEBHOOK_ID" ]; then
  echo "WEBHOOK_ID is missing in $CONF" >&2
  exit 1
fi

fullscreen() { systemctl --user -q is-active tv-fullscreen.target; }
audio() { LC_ALL=C pactl list sink-inputs 2>/dev/null | grep -q 'Corked: no'; }
send() {
  curl -s -m 3 -o /dev/null -X POST -H 'Content-Type: application/json' \
    -d "{\"playing\": $1}" "$HA_URL/api/webhook/$WEBHOOK_ID"
}

last=false
while true; do
  if fullscreen && audio; then now=true; else now=false; fi
  [ "$1" = "--debug" ] && echo "$(date +%T) playing=$now"
  if [ "$now" = true ] || [ "$last" = true ]; then send "$now"; fi
  last=$now
  sleep 5
done
