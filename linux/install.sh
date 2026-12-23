#!/usr/bin/env bash
# Usage: ./install.sh [webhook-id]   Run as the desktop user, not root.
set -euo pipefail
cd "$(dirname "$0")"

if [ "$(id -u)" = 0 ]; then echo "Run this as the desktop user, not root." >&2; exit 1; fi
for c in pactl curl kpackagetool6 kwriteconfig6 busctl; do
  command -v "$c" >/dev/null || { echo "Missing command: $c" >&2; exit 1; }
done

conf="$HOME/.config/tv-light.conf"
mkdir -p ~/.local/bin ~/.config/systemd/user

if [ -n "${1:-}" ] || [ ! -e "$conf" ]; then
  id="${1:-$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')}"
  (umask 077; printf 'HA_URL="http://localhost:8123"\nWEBHOOK_ID="%s"\n' "$id" > "$conf")
fi

install -m 755 tv-light.sh ~/.local/bin/tv-light.sh
install -m 644 tv-fullscreen.target tv-light.service ~/.config/systemd/user/

# Remove earlier manual setups, so the script never runs twice.
rm -f ~/.config/autostart/tv-light.desktop
systemctl --user stop tv-light.service 2>/dev/null || true
pkill -u "$(id -u)" -f tv-light.sh || true

systemctl --user daemon-reload
kpackagetool6 --type=KWin/Script -i kwin 2>/dev/null || kpackagetool6 --type=KWin/Script -u kwin
kwriteconfig6 --file kwinrc --group Plugins --key tvlightEnabled true
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure

systemctl --user enable tv-light.service
systemctl --user restart tv-light.service

echo "Installed and running. The webhook id is in $conf"
echo "Status: systemctl --user status tv-light.service"
