#!/usr/bin/env bash
# Usage: ./install.sh [webhook-id]   Run as the desktop user, not root.
set -euo pipefail
cd "$(dirname "$0")"

if [ "$(id -u)" = 0 ]; then echo "Run this as the desktop user, not root." >&2; exit 1; fi
for c in pactl curl kpackagetool6 kwriteconfig6 busctl; do
  command -v "$c" >/dev/null || { echo "Missing command: $c" >&2; exit 1; }
done

conf="$HOME/.config/tv-light.conf"
mkdir -p ~/.local/bin ~/.config/systemd/user ~/.config/autostart

if [ -n "${1:-}" ] || [ ! -e "$conf" ]; then
  id="${1:-$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')}"
  (umask 077; printf 'HA_URL="http://localhost:8123"\nWEBHOOK_ID="%s"\n' "$id" > "$conf")
fi

install -m 755 tv-light.sh ~/.local/bin/tv-light.sh
install -m 644 tv-fullscreen.target ~/.config/systemd/user/
cat > ~/.config/autostart/tv-light.desktop <<EOF
[Desktop Entry]
Type=Application
Name=TV light
Exec=$HOME/.local/bin/tv-light.sh
EOF

systemctl --user daemon-reload
kpackagetool6 --type=KWin/Script -i kwin 2>/dev/null || kpackagetool6 --type=KWin/Script -u kwin
kwriteconfig6 --file kwinrc --group Plugins --key tvlightEnabled true
busctl --user call org.kde.KWin /KWin org.kde.KWin reconfigure

echo "Installed. The webhook id is in $conf"
echo "Test with: ~/.local/bin/tv-light.sh --debug   Then log out and in."
