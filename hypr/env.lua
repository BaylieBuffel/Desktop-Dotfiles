---- ENV ----
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QS_ICON_THEME", "Papirus-Dark") -- app icons in the Quickshell start menu
-- Qt apps take their style and dark palette from qt6ct (~/.config/qt6ct, set up by install.sh)
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("EDITOR", "/usr/bin/nvim")
hl.env("VISUAL", "/usr/bin/nvim") -- some programs check this one first
