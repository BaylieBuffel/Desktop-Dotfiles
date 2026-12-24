#!/usr/bin/env bash
# Installs the minimal Hyprland + Quickshell config on a CachyOS desktop PC.
# Existing files are backed up, never deleted. Configs are symlinked back to
# this repo, so editing the files here changes the live config.
set -euo pipefail

DOTS="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}"
STAMP="$(date +%Y%m%d-%H%M%S)"

say() { printf '\e[1;34m::\e[0m %s\n' "$*"; }

# 1. Packages (only the missing ones get installed)
PKGS=(kitty brightnessctl playerctl spotifyd wireplumber upower
      grim slurp wl-clipboard cliphist ttf-jetbrains-mono-nerd hyprpolkitagent
      matugen openrgb python-pyusb cava fastfetch
      bluez bluez-utils python-gobject
      neovim
      # screenshots (scripts/screenshot)
      libnotify satty jq xdg-user-dirs
      # AIO cooler LCD (TUF-LCD, section below; python-pyusb and playerctl are above)
      python-pillow python-psutil pyside6 noto-fonts ffmpeg
      # quick access menu: Wi-Fi, power mode, night light, monitor brightness (DDC/CI)
      networkmanager power-profiles-daemon hyprsunset ddcutil
      # dark theme for apps (section "Dark theme" below)
      xdg-desktop-portal-gtk adw-gtk-theme qt6ct papirus-icon-theme bibata-cursor-theme
      # browser (browser/) and file manager (luciole/)
      librewolf luciole
      # to rebuild Quickshell after Qt upgrades (scripts/qs-rebuild)
      base-devel git cli11 cmake ninja qt6-shadertools spirv-tools vulkan-headers wayland-protocols)
# Quickshell: the repo package, unless the AUR quickshell-git is installed instead
pacman -Qq quickshell-git &>/dev/null || PKGS+=(quickshell)
MISSING=()
for p in "${PKGS[@]}"; do pacman -Qq "$p" &>/dev/null || MISSING+=("$p"); done
if ((${#MISSING[@]})); then
    say "Installing: ${MISSING[*]}"
    sudo pacman -S --needed --noconfirm "${MISSING[@]}"
else
    say "All packages already installed"
fi

# Services the bar uses: Bluetooth menu/agent and the power mode tile
for s in bluetooth power-profiles-daemon; do
    if ! systemctl is-enabled -q "$s" 2>/dev/null; then
        sudo systemctl enable --now "$s"
        say "Enabled $s"
    fi
done

# 2. Link a file/dir from the repo into place, backing up whatever is there
link() {
    local src="$1" dst="$2"
    mkdir -p "$(dirname "$dst")"
    if [[ -L "$dst" && "$(readlink -f "$dst")" == "$(readlink -f "$src")" ]]; then
        say "Already linked: $dst"; return
    fi
    if [[ -e "$dst" || -L "$dst" ]]; then
        mv "$dst" "$dst.bak-$STAMP"
        say "Backed up $dst -> $dst.bak-$STAMP"
    fi
    ln -s "$src" "$dst"
    say "Linked $dst"
}

# Hyprland config is split into hypr/*.lua (hyprland.lua requires the rest)
for f in "$DOTS"/hypr/*.lua; do
    link "$f" "$CFG/hypr/$(basename "$f")"
done
link "$DOTS/quickshell/minimal"    "$CFG/quickshell/minimal"
link "$DOTS/fastfetch"             "$CFG/fastfetch"
link "$DOTS/fetch"                 "$CFG/fetch"   # config for fetch-git (AUR, not installed here)
link "$DOTS/luciole/config.toml"   "$CFG/luciole/config.toml"
# A shell.qml directly in ~/.config/quickshell makes Quickshell ignore every named config
# (so `qs -c minimal` can't be found): back it up.
if [[ -e "$CFG/quickshell/shell.qml" ]]; then
    mv "$CFG/quickshell/shell.qml" "$CFG/quickshell/shell.qml.bak-$STAMP"
    say "Backed up $CFG/quickshell/shell.qml (it hid the minimal config)"
fi
link "$DOTS/scripts/wallcolors"     "$HOME/.local/bin/wallcolors"
link "$DOTS/scripts/btagent"        "$HOME/.local/bin/btagent"
link "$DOTS/scripts/screenshot"     "$HOME/.local/bin/screenshot"
link "$DOTS/scripts/monbright"      "$HOME/.local/bin/monbright"
link "$DOTS/scripts/spotifyctl"     "$HOME/.local/bin/spotifyctl"
link "$DOTS/scripts/tuflcd"         "$HOME/.local/bin/tuflcd"

# Terminal colours from the wallpaper (written by wallcolors)
KITTY_INC='include ~/.local/state/wallcolors/kitty.conf'
if [[ -f "$CFG/kitty/kitty.conf" ]] && ! grep -qxF "$KITTY_INC" "$CFG/kitty/kitty.conf"; then
    printf '\n# wallpaper colours (wallcolors)\n%s\n' "$KITTY_INC" >> "$CFG/kitty/kitty.conf"
    say "Added wallpaper colours to kitty.conf"
fi

# Dark theme for apps, without any KDE/Plasma packages. GTK 4/libadwaita and portal-aware
# apps read the colour-scheme preference (gsettings, served by xdg-desktop-portal-gtk);
# GTK 3 gets adw-gtk3-dark; Qt uses qt6ct (QT_QPA_PLATFORMTHEME=qt6ct in hypr/env.lua) with
# a palette. The colours of all three come from the wallpaper (wallcolors); until it has run, GTK
# uses its own dark colours and Qt a copy of qt6ct's "darker" palette. An existing qt6ct.conf keeps
# everything but that stock palette and an unset icon theme.
ini_set() {  # ini_set FILE SECTION KEY VALUE
    python3 - "$@" <<'PY'
import configparser, os, sys
f, sec, key, val = sys.argv[1:]
c = configparser.ConfigParser(interpolation=None); c.optionxform = str
c.read(f)
if not c.has_section(sec): c.add_section(sec)
c[sec][key] = val
os.makedirs(os.path.dirname(f) or ".", exist_ok=True)
with open(f, "w") as out: c.write(out, space_around_delimiters=False)
PY
}
gsettings set org.gnome.desktop.interface color-scheme prefer-dark
gsettings set org.gnome.desktop.interface gtk-theme adw-gtk3-dark
gsettings set org.gnome.desktop.interface icon-theme Papirus-Dark
gsettings set org.gnome.desktop.interface cursor-theme Bibata-Modern-Ice
gsettings set org.gnome.desktop.interface cursor-size 24
for v in 3.0 4.0; do
    ini_set "$CFG/gtk-$v/settings.ini" Settings gtk-application-prefer-dark-theme true
    ini_set "$CFG/gtk-$v/settings.ini" Settings gtk-icon-theme-name Papirus-Dark
    ini_set "$CFG/gtk-$v/settings.ini" Settings gtk-cursor-theme-name Bibata-Modern-Ice
    link "$DOTS/gtk/gtk${v%.0}.css" "$CFG/gtk-$v/gtk.css"
    link "$STATE/wallcolors/gtk${v%.0}.css" "$CFG/gtk-$v/wallcolors.css"
done
ini_set "$CFG/gtk-3.0/settings.ini" Settings gtk-theme-name adw-gtk3-dark
QT_CONF="$CFG/qt6ct/qt6ct.conf" QT_COLORS="$CFG/qt6ct/wallcolors.conf"
mkdir -p "$CFG/qt6ct"
[[ -f "$QT_COLORS" ]] || install -m644 /usr/share/qt6ct/colors/darker.conf "$QT_COLORS"
if [[ ! -f "$QT_CONF" ]]; then
    printf '%s\n' '[Appearance]' 'custom_palette=true' "color_scheme_path=$QT_COLORS" \
        'icon_theme=Papirus-Dark' 'style=Fusion' > "$QT_CONF"
    say "Wrote a dark qt6ct config for Qt apps"
else
    if grep -q '^color_scheme_path=/usr/share/qt6ct/colors/darker.conf$' "$QT_CONF"; then
        ini_set "$QT_CONF" Appearance color_scheme_path "$QT_COLORS"
    fi
    grep -q '^icon_theme=' "$QT_CONF" || ini_set "$QT_CONF" Appearance icon_theme Papirus-Dark
fi
say "Dark theme set for GTK and Qt apps"

# Firefox / LibreWolf: tabs in Sidebery instead of on top, wallpaper colours. Sidebery reads its
# settings from the managed-storage file, which both browsers look for in /usr/lib/mozilla.
# (Not in ~/.librewolf or ~/.mozilla: creating those can make the browser look for its profiles there.)
SIDEBERY="/usr/lib/mozilla/managed-storage/{3c078156-979c-498b-8990-85f7987dd929}.json"
if [[ "$(readlink "$SIDEBERY" 2>/dev/null)" != "$DOTS/browser/sidebery.json" ]]; then
    sudo mkdir -p "$(dirname "$SIDEBERY")"
    sudo ln -sfn "$DOTS/browser/sidebery.json" "$SIDEBERY"
    say "Linked the Sidebery settings"
fi
"$DOTS/browser/setup.sh"
xdg-mime default dev.noctalia.luciole.desktop inode/directory

# Default editor: nvim. hypr/env.lua sets EDITOR/VISUAL for the Hyprland session; the fish
# universal variables cover shells started outside it (SSH, TTY, other desktops). Programs that
# ignore both run "vi", which Arch's vim package doesn't provide, so point that at nvim too.
if command -v fish &>/dev/null; then
    fish -c 'set -Ux EDITOR /usr/bin/nvim; set -Ux VISUAL /usr/bin/nvim'
fi
if ! command -v vi &>/dev/null; then
    sudo ln -s /usr/bin/nvim /usr/local/bin/vi
    say "Linked vi to nvim"
fi

# Womier SK80 keyboard RGB: driver from github.com/BaylieBuffel/womier-sk80 + its udev rule
# (a working copy in ~/Projects is used instead of cloning one)
SK80="$HOME/Projects/womier-sk80"
[[ -x "$SK80/bin/sk80ctl" ]] || SK80="$HOME/.local/src/womier-sk80"
[[ -d "$SK80" ]] || git clone --depth 1 https://github.com/BaylieBuffel/womier-sk80 "$SK80"
link "$SK80/bin/sk80ctl" "$HOME/.local/bin/sk80ctl"
if ! cmp -s "$SK80/udev/99-womier-sk80.rules" /etc/udev/rules.d/99-womier-sk80.rules; then
    sudo install -Dm644 "$SK80/udev/99-womier-sk80.rules" /etc/udev/rules.d/99-womier-sk80.rules
    sudo udevadm control --reload-rules && sudo udevadm trigger --attr-match=idVendor=05ac
    say "Installed SK80 udev rule"
fi

# ASUS TUF LC III 360 cooler LCD: github.com/BaylieBuffel/TUF-LCD (a working copy in ~/Projects
# is used instead of cloning one). The udev rule lets the logged-in user write to it; its number
# must be below 73, where systemd applies uaccess.
TUF_LCD="$HOME/Projects/TUF-LCD"
[[ -f "$TUF_LCD/tuf_lcd.py" ]] || TUF_LCD="$HOME/.local/src/TUF-LCD"
[[ -d "$TUF_LCD" ]] || git clone --depth 1 https://github.com/BaylieBuffel/TUF-LCD "$TUF_LCD"
link "$TUF_LCD/tuf_lcd.py" "$HOME/.local/bin/tuf_lcd"
TUF_RULE='SUBSYSTEM=="usb", ATTR{idVendor}=="0b05", ATTR{idProduct}=="1c7b", MODE="0660", TAG+="uaccess"'
if [[ "$(cat /etc/udev/rules.d/70-tuf-lcd.rules 2>/dev/null)" != "$TUF_RULE" ]]; then
    printf '%s\n' "$TUF_RULE" | sudo install -Dm644 /dev/stdin /etc/udev/rules.d/70-tuf-lcd.rules
    sudo udevadm control --reload-rules
    sudo udevadm trigger --subsystem-match=usb --attr-match=idVendor=0b05 --attr-match=idProduct=1c7b
    say "Installed TUF LCD udev rule"
fi

# Rebuild Quickshell automatically after Qt upgrades (a Quickshell built against an older
# Qt can crash). Copied, not linked: the hook runs it as root, so it must be root-owned.
# Rerun install.sh after editing scripts/qs-rebuild.
QS_HOOK="[Trigger]
Operation = Install
Operation = Upgrade
Type = Package
Target = qt6-base
Target = quickshell

[Action]
Description = Checking whether Quickshell needs a rebuild for the new Qt...
When = PostTransaction
Exec = /usr/local/bin/qs-rebuild --hook $USER"
# Only for the repo package: an AUR quickshell-git gets rebuilt by your AUR helper instead.
if pacman -Qq quickshell-git &>/dev/null; then
    say "quickshell-git is installed: skipping the rebuild hook (rebuild it with paru after Qt upgrades)"
elif ! cmp -s "$DOTS/scripts/qs-rebuild" /usr/local/bin/qs-rebuild \
   || [[ "$(cat /etc/pacman.d/hooks/quickshell-rebuild.hook 2>/dev/null)" != "$QS_HOOK" ]]; then
    sudo install -Dm755 "$DOTS/scripts/qs-rebuild" /usr/local/bin/qs-rebuild
    printf '%s\n' "$QS_HOOK" | sudo install -Dm644 /dev/stdin /etc/pacman.d/hooks/quickshell-rebuild.hook
    say "Installed Quickshell rebuild hook"
fi

# 3. Remove Caelestia if it's still around
if [[ -d "$CFG/quickshell/caelestia" ]] || systemctl --user cat caelestia-shell.service &>/dev/null; then
    "$DOTS/remove-caelestia.sh"
fi

# 4. Apply now if we're inside Hyprland
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    hyprctl reload >/dev/null && say "Reloaded Hyprland"
    pkill -x qs 2>/dev/null || true
    setsid -f qs -c minimal >/dev/null 2>&1
    say "Started Quickshell"
fi

say "Done. SUPER+Return terminal, SUPER+R launcher, SUPER+Space start menu, SUPER+Q close, SUPER+C Claude, SUPER+SHIFT+V clipboard (Quickshell), SUPER+SHIFT+W wallpaper, SUPER+SHIFT+R restart bar, SUPER+/ keybinds."
