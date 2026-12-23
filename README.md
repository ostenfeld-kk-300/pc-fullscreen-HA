# pc-fullscreen-ha

Tells Home Assistant when a Linux computer plays something in fullscreen, and
uses it to fade a light out during the film and back up afterwards.

The light can follow two other sources as well:

| Source | How |
|---|---|
| Linux computer | Fullscreen window + sound, sent to a webhook |
| Android TV box | `dumpsys audio` over ADB, for boxes that always report `idle` |
| Google Cast | The Cast `media_player` state |

All three feed one sensor with a 20 second off delay, so changing source,
changing channel or a short pause does not make the light jump.

## Requirements

- Home Assistant 2024.10 or newer
- For the computer: KDE Plasma 6 on Wayland, systemd, `pactl` and `curl`
- For an Android TV box: the Android Debug Bridge integration, connected to the box

## Home Assistant

1. Copy `homeassistant/tv_light.yaml` to `/config/packages/` and enable packages
   in `configuration.yaml`:

   ```yaml
   homeassistant:
     packages: !include_dir_named packages
   ```

2. Replace these entities with your own:

   | Entity | What it is |
   |---|---|
   | `media_player.bongotv` | Cast entity |
   | `media_player.bongotv_debug_usb` | ADB entity |
   | `light.couch` | The light |

3. Add a long random id to `secrets.yaml`. It works like a password:

   ```yaml
   tv_light_webhook_id: "your-long-random-id"
   ```

4. Check the configuration and restart Home Assistant.

## Linux computer

Run as the desktop user, with the id from `secrets.yaml`:

```bash
cd linux
./install.sh your-long-random-id
```

This installs a systemd user service that starts at login and restarts if it
fails. Settings are in `~/.config/tv-light.conf`. Change `HA_URL` there if Home
Assistant runs on another machine, then restart the service:

```bash
systemctl --user restart tv-light.service
systemctl --user status tv-light.service
```

To see what it detects, play a fullscreen video and run:

```bash
~/.local/bin/tv-light.sh --debug
```

It should print `playing=true`, and `playing=false` when paused. If it never
changes, log out and in once so KWin loads the script.

To uninstall:

```bash
systemctl --user disable --now tv-light.service
kpackagetool6 --type=KWin/Script -r tvlight
rm ~/.config/systemd/user/tv-light.service ~/.config/systemd/user/tv-fullscreen.target
rm ~/.local/bin/tv-light.sh ~/.config/tv-light.conf
systemctl --user daemon-reload
```

## Good to know

- The light must be on when playback starts, otherwise nothing is saved or restored.
- If someone turns the light on during a film, it is left alone.
- The light starts fading within about 5 seconds and returns about 20-25 seconds after a stop.
- Any app with media sound counts on the Android box. On the computer, so does a
  fullscreen game.

## Troubleshooting the Android TV box

Run this with `androidtv.adb_command` and read `adb_response` on the ADB entity:

```bash
dumpsys audio | grep 'AudioPlaybackConfiguration.*state:started.*USAGE_MEDIA' | sed 's/.*pid:\([0-9]*\)\/.*/\1/' | sort -u | tr '\n' ' '; echo done
```

A number followed by `done` means something is playing. Only `done` means nothing is.

## License

MIT
