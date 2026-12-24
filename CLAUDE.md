# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Minimal Hyprland + Quickshell setup for a desktop PC running CachyOS (it replaced the Caelestia shell). It is the desktop variant of the Steam Deck dotfiles (`../Deck-Dotfiles`): no rotated panel, touchscreen, extest, Steam radial menu or power-button bind, and blur and shadows are on. There is no build step and no test suite.

## Live config: edit in place

Edit config files in this repo directly, since they are symlinked into the live config. `install.sh` creates the links (backing up anything already there as `*.bak-<timestamp>`, never deleting):

| Repo path | Linked to |
|---|---|
| `hypr/*.lua` (each file separately) | `~/.config/hypr/` |
| `quickshell/minimal/` (whole dir) | `~/.config/quickshell/minimal` |
| `fastfetch/` (whole dir) | `~/.config/fastfetch` |
| `fetch/` (whole dir; for the AUR `fetch-git`, which `install.sh` doesn't install) | `~/.config/fetch` |
| `luciole/config.toml` | `~/.config/luciole/config.toml` |
| `gtk/gtk3.css`, `gtk/gtk4.css` | `~/.config/gtk-3.0/gtk.css`, `~/.config/gtk-4.0/gtk.css` |
| `browser/user.js`, `browser/userChrome.css` | the default Firefox/LibreWolf profile (by `browser/setup.sh`) |
| `browser/sidebery.json` | `/usr/lib/mozilla/managed-storage/{3c078156-979c-498b-8990-85f7987dd929}.json` |
| `scripts/wallcolors`, `scripts/btagent`, `scripts/screenshot`, `scripts/monbright`, `scripts/spotifyctl`, `scripts/tuflcd` | `~/.local/bin/` |

Consequences: a new QML file in `quickshell/minimal/` is live immediately, but a new `hypr/*.lua` file needs `./install.sh` re-run, and a new script needs its own `link` line added to `install.sh`. A new runtime dependency belongs in the `PKGS` array in `install.sh` (pacman packages).

Exception (only with the repo `quickshell` package; with the AUR `quickshell-git` install.sh skips this and keeps it): `scripts/qs-rebuild` is copied (root-owned) to `/usr/local/bin/qs-rebuild`, because the pacman hook `/etc/pacman.d/hooks/quickshell-rebuild.hook` runs it as root after any `qt6-base` or `quickshell` upgrade. Rerun `./install.sh` after editing it. When the Qt version Quickshell was built against differs from the installed `qt6-base`, it builds Arch's quickshell PKGBUILD (in `~/.local/src/quickshell-pkg`, pkgrel `N.99`) as the user in a background `qs-rebuild` systemd unit, installs it and sends a notification. Logs: `journalctl -u qs-rebuild`; by hand: `qs-rebuild` / `qs-rebuild --check`.

`install.sh` is idempotent and is the full setup: installs missing packages (Quickshell from the repo unless `quickshell-git` is installed), enables the `bluetooth` and `power-profiles-daemon` services, links files (and backs up a top-level `~/.config/quickshell/shell.qml`, which would hide every named config), uses the Womier SK80 keyboard driver from `~/Projects/womier-sk80` (or clones it to `~/.local/src/womier-sk80` if that is missing) and installs its udev rule, does the same for the cooler LCD tool (`~/Projects/TUF-LCD` or `~/.local/src/TUF-LCD`, linked as `~/.local/bin/tuf_lcd`; its udev rule is written by `install.sh` itself), runs `remove-caelestia.sh` if Caelestia is still present, then reloads Hyprland and restarts Quickshell.

## Applying and checking changes

- Hyprland: `hyprctl reload` (Lua errors show up in `hyprctl` / Hyprland's notification).
- Quickshell: `pkill -x qs; qs -c minimal` (bound to SUPER+SHIFT+R). Run `qs -c minimal` in a terminal to see QML errors and `console.log` output.
- Quickshell IPC, handy for testing popups without keybinds: `qs -c minimal ipc call <target> <fn>`. Targets: `menu`, `keybinds`, `clipboard`, `wallpaper` (also `set <path>`, `random`, `get`), `bluetooth` (also `power`, `connect <name>`), `media` (`playPause`, `nextTrack`, `previousTrack`), `spotify` (also `resume`), `audio`, `notifications` (also `dnd`, `clearAll`), `brightness` (only `set <percent>`, `get`), `monitors` and `fans` (both `set <percent>`, `get`), `screenshot`, `quick`, `wifi`, `lcd` (also `start`, `stop`, `layout <dashboard|gauges|clock|music>`). Don't name an IPC function `next` or `previous`: that breaks Quickshell's IPC entirely.
- Theme from a wallpaper by hand: `wallcolors [IMAGE]`.
- Stuck in the `keyrecord` submap (keybinds menu crashed mid-recording): SUPER+SHIFT+Escape.

## Hyprland config is Lua, not hyprlang

`hypr/hyprland.lua` only `require`s the section files (`monitors`, `env`, `autostart`, `looks`, `input`, `keys`, `rules`). Everything uses Hyprland's Lua API (`hl.config`, `hl.bind`, `hl.dsp.*`, `hl.window_rule`, `hl.on("hyprland.start", …)`), with type stubs from `/usr/share/hypr/stubs` (see `hypr/.luarc.json`). `programs.lua` is a shared module returning program names, required by `keys.lua`.

In `keys.lua`, every bind goes through the local `bind(keys, description, dispatcher, opts)` helper and needs a unique description: the keybinds menu (SUPER+/, `KeybindsMenu.qml`) lists binds by description from `hyprctl binds -j`. Its changes live in `~/.local/state/keybinds/overrides.lua`, which `keys.lua` reads: `keys[description] = { keys, cmd, off }` changes, replaces (with a shell command) or turns off a built-in bind, and `custom = { { desc, keys, cmd } }` are binds added in the menu. `overrides.json` is the menu's own copy, with each bind's default keys. Renaming a description orphans its override. While recording keys the menu switches Hyprland to the empty `keyrecord` submap so keys reach it instead of running binds.

Monitors: `monitors.lua` puts every output at its preferred mode with automatic placement; add per-output `hl.monitor` lines for fixed positions or refresh rates (`hyprctl monitors` lists names). Blur and shadows are on.

## Wallpaper-driven theming (spans several files)

1. Quickshell (`shell.qml`) draws the wallpaper itself (`Wallpaper.qml`, Background layer; no hyprpaper/swww), with the background audio visualizer on top of it. Images come from `$QS_WALLPAPER_DIR` or `~/Pictures/Wallpapers`; the choice is saved in `~/.local/state/quickshell-minimal/wallpaper` and restored at startup.
2. On every wallpaper change (and at startup) `shell.qml` runs `~/.local/bin/wallcolors <path>` detached.
3. `wallcolors` (Python) gets a Material You palette from `matugen` and writes to `~/.local/state/wallcolors/`:
   - `colors.json` is watched live by `shell.qml` (`FileView`) and becomes the shell theme;
   - `kitty.conf` is included from the user's kitty.conf, and kitty is reloaded with SIGUSR1;
   - `hypr.lua` is `dofile`d by `hypr/looks.lua` for border colours, then `hyprctl reload`;
   - the accent is also sent via OpenRGB to the mouse and to the case fans (all on the MSI board's Mystic Light ARGB headers, set to Static; device names in `WALLCOLORS_MOUSE` / `WALLCOLORS_FANS`), and to the SK80 keyboard via `sk80ctl`. The ASUS TUF LC III cooler isn't supported by OpenRGB; its LCD gets the colours through `tuflcd theme` if its menu is set to follow the wallpaper.
   - app themes: `gtk3.css`/`gtk4.css` (imported by `gtk/*.css`, read when an app starts), `firefox.css` and `userContent.css` (read when the browser starts), and outside that folder `~/.config/qt6ct/wallcolors.conf` and `~/.config/luciole/colors.toml` (both picked up live).
   It holds a file lock so rapid wallpaper changes queue up, and only rewrites files whose content changed.
4. Every consumer has a Catppuccin Mocha fallback for when the generated files don't exist yet; keep those fallbacks when changing colour handling.

## Square corners

Nothing is rounded: `rounding = 0` in `hypr/looks.lua`, `radius: 0` in the QML files, `border-radius: 0` in `gtk/*.css` and `browser/*.css`, `corner_radius_scale = 0.0` in `luciole/config.toml`. Keep new UI square. (Qt's Fusion style draws its own slight rounding, which qt6ct can't turn off.)

## Dark theme for apps

No KDE/Plasma packages. `install.sh` sets the freedesktop colour-scheme to `prefer-dark` (gsettings, served to apps by `xdg-desktop-portal-gtk`), GTK 3 to `adw-gtk3-dark`, icons to Papirus-Dark, the cursor to Bibata-Modern-Ice, and Qt to qt6ct (`QT_QPA_PLATFORMTHEME=qt6ct` in `env.lua`) with Fusion and the wallpaper palette `~/.config/qt6ct/wallcolors.conf`. That palette lists one colour per `QPalette` role in Qt's order (22). An existing `qt6ct.conf` only has its stock `darker` palette and unset icon theme replaced. `autostart.lua` imports the Qt theme into the systemd user env and restarts the portal. Check with `gdbus call --session -d org.freedesktop.portal.Desktop -o /org/freedesktop/portal/desktop -m org.freedesktop.portal.Settings.ReadOne org.freedesktop.appearance color-scheme` (1 = dark). The polkit agent is `hyprpolkitagent` (a systemd user unit started by `autostart.lua`).

## File manager

Luciole (`programs.lua`, SUPER+E's `files`; from noctalia-dev, not the font of that name). `luciole/config.toml` is the base; its Settings window saves to `~/.config/luciole/settings.toml`, which wins and isn't in the repo. Check edits with `luciole config validate luciole/config.toml`.

## Browser (Firefox / LibreWolf)

Tabs are in the Sidebery extension's sidebar and the top tab strip is hidden. `browser/setup.sh` (run by `install.sh`; rerun it after creating a profile) links the files into each browser's default profile. All changes need a browser restart.
- `userChrome.css`: the browser window. It `@import`s `wallcolors.css` (the generated `firefox.css`).
- `userContent.css`: Sidebery's look (its `--s-*` and `--tabs-*` variables) and the new tab page. `@import` doesn't work in this file, so the profile links to the copy `wallcolors` writes with the colours on top: run `wallcolors` after editing it.
- `sidebery.json`: Sidebery's settings, read through `storage.managed`. They win over its own settings page, so change them here; settings not listed stay editable there. Don't put it in `~/.librewolf` or `~/.mozilla`: creating those can make the browser look for its profiles there.
- `user.js` reopens Sidebery at each start through `sidebar.backupState`. If the sidebar is closed there are no tabs in sight: Ctrl+E (Sidebery's default) toggles it.

## Default editor

nvim, set in three places: `EDITOR`/`VISUAL` in `hypr/env.lua` (imported into the systemd user env by `autostart.lua`), fish universal variables (set by `install.sh`, for shells outside Hyprland), and a `/usr/local/bin/vi` link to nvim for programs that run `vi` directly.

## Quickshell structure

`shell.qml` is the `ShellRoot` and owns all shared state: the palette, wallpaper, the active MPRIS player, and a single `popup`/`popupScreen` pair (only one popup is open at a time). Per screen (`Variants` over `Quickshell.screens`) it creates the bar plus each popup component (`StartMenu`, `WallpaperPicker`, `ClipboardMenu`, `TrayMenu`, `BluetoothMenu`, `MediaPanel`, `SpotifyMenu`, `AudioMenu`, `NotificationPanel`, `ScreenshotMenu`, `QuickMenu`, `WifiMenu`, `LcdMenu`). Each popup is a `PanelWindow` that receives `theme: root` (colours, font, helpers like `fileUrl`) and `bar`, uses `HyprlandFocusGrab` to close on outside clicks, and emits `closeRequested()` instead of changing state itself. Follow that pattern for new popups and add an `IpcHandler` in `shell.qml` if it needs a keybind.

Helper processes started by `shell.qml`:
- `btagent` (Python, python-gobject): BlueZ "NoInputNoOutput" default pairing agent, since Quickshell can start pairings but can't answer them. Restarted after 5 s if it exits, and dies with its parent via `PR_SET_PDEATHSIG`. It only authorises services for trusted devices; `BluetoothMenu` marks a device trusted before pairing.
- `cava -p cava.conf`, only while music plays, feeding `Visualizer.qml` (14 bars, values 0 to 100 separated by `;`).
- A second `cava -p cava-bg.conf` (stereo, 64 bars = 32 per channel, 60 fps), also only while music plays, feeding `BackgroundVisualizer.qml`: drawn inside `Wallpaper.qml` on top of the image (so behind every window), flush with the bottom and side edges, 30% of the screen tall, in the accent colour at 55% opacity, fading in and out with playback. Left half = left channel, right half = right channel; cava puts the bass in the centre, so `level()` reverses each half to put the bass at the screen edges and the highs in the middle.
- `cliphist` for `ClipboardMenu` (Hyprland's autostart runs `wl-paste --watch cliphist store`).

Notifications: `shell.qml` holds the `NotificationServer`, so Quickshell is the desktop's notification daemon (don't install mako/dunst). Every notification stays in `trackedNotifications` as the history until dismissed or closed by its app (max 100, lost when Quickshell restarts); `toastIds` are the ones also shown as popups by `NotificationPopups`. Both views draw `NotificationCard`. Do not disturb only lets urgent ones pop up and is saved in `~/.local/state/quickshell-minimal/dnd`. `expireTimeout` is in milliseconds, although Quickshell's docs say seconds.

Monitor brightness: `scripts/monbright get|set N` runs ddcutil (DDC/CI, VCP 0x10) on every external monitor; each monitor's I2C bus and maximum are cached in `$XDG_RUNTIME_DIR/monbright-buses` (delete it after plugging in a monitor), so a change is one `setvcp` per monitor, with `--skip-ddc-checks` once the monitor is cached (~0.25 s instead of ~1.2 s). Its slider is hidden when no monitor answers. Fan brightness: `wallcolors --fan-brightness [N]` saves N in `~/.local/state/wallcolors/fan-brightness` and recolours only the fans with the LED colour scaled to N% (works in any board mode; full wallpaper runs keep it); tapping the fan icon toggles 0/100. Both setters in `shell.qml` queue only the latest value while a call is running. `autostart.lua` starts `openrgb --server`; every `openrgb` call in `wallcolors` goes through it (~25 ms; without it each call re-detects devices for ~1.5 s, but still works). Don't add `--noautoconnect` back.

Backlight brightness: percentages use brightnessctl's `-e4` curve in both `shell.qml` and `keys.lua`; keep them the same. The slider in `QuickMenu` follows the sysfs file, so key presses show up too.

Quick access menu (`QuickMenu`, SUPER+A): tiles for Wi-Fi, Bluetooth, power profile, do not disturb, night light and screenshots, wallpapers, sliders for brightness (laptop backlight), monitor brightness, case fan brightness and volume (the volume arrow opens `AudioMenu`), and power buttons (all but Sleep ask for a second tap). Night light is `hyprsunset`, run by `shell.qml`; its tile only shows when that is installed. Sliders use `LevelSlider`. The Wi-Fi tile opens `WifiMenu` (Quickshell.Networking on NetworkManager), which scans only while open; a new network that fails to connect is forgotten again, because NetworkManager saves it before trying. WPA/WPA2/WPA3 passwords and open networks only, no enterprise or hidden ones.

Spotify: the bar's Spotify button opens `SpotifyMenu` (recently played, playlists, search); the play button next to it, shown while there is no MPRIS player, resumes. Both run `scripts/spotifyctl` (Web API, PKCE login with the user's own client ID, saved in `~/.local/state/spotifyctl/auth.json`; never commit it), which plays on the local `spotifyd`, found by its device name. Logins last about 180 days; the menu then shows its setup page again. Songs are played inside their playlist or album so music continues after them.

Cooler LCD: `LcdMenu` (from its tile in `QuickMenu`) edits the TUF-LCD repo's `tuf_config.json` through `scripts/tuflcd`, the same file its `config_gui.py` uses. `shell.qml` holds the state (`lcd`, the last `tuflcd status`) and batches changes (`lcdSet`); every tuflcd command except `preview`, `pick`, `gui` and `theme` prints the new status. `tuf_lcd` runs as the systemd user unit `tuf-lcd` (logs: `journalctl --user -u tuf-lcd`) and reloads the config when the file changes, so only on/off restarts it. Drawing, layouts and media fitting live in TUF-LCD's `tuf_lcd.py`; `tuflcd preview` imports it, so the preview always matches. "Colours from the wallpaper" and "Start at login" (`tuflcd login` in `autostart.lua`) are saved in `~/.local/state/tuflcd/options.json`.

Screenshots: `scripts/screenshot region|window|screen [DELAY]` (grim, slurp) saves to `~/Pictures/Screenshots`, copies, and sends a notification whose buttons it waits for (Edit opens satty). `ScreenshotMenu` just runs it. The layer rule in `hypr/rules.lua` turns off fade-outs that would otherwise end up in the picture.

`StartMenu` sorts apps by launch count, stored via `Quickshell.statePath("app-usage.json")`. App icons use the `QS_ICON_THEME` env var set in `hypr/env.lua`.
