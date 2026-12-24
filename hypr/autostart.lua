---- AUTOSTART ----
hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start hyprpolkitagent")
	-- Share the Qt theme and editor vars with systemd user services, then restart the portal so
	-- it picks them up (apps get the dark colour-scheme preference from its Settings portal)
	hl.exec_cmd("systemctl --user import-environment QT_QPA_PLATFORMTHEME EDITOR VISUAL; systemctl --user restart xdg-desktop-portal")
	-- OpenRGB server: finds the RGB devices once, so wallcolors (fan/mouse colour, the fan
	-- brightness slider) sets them in milliseconds instead of re-detecting every time
	hl.exec_cmd("openrgb --server >/dev/null 2>&1")
	hl.exec_cmd("qs -c minimal")
	hl.exec_cmd("steam -silent") -- starts in the tray
	-- Qt only checks for a tray once, at startup: wait for Quickshell's, or there is no icon
	hl.exec_cmd("gdbus wait --session --timeout 30 org.kde.StatusNotifierWatcher; deskflow")
	hl.exec_cmd("wl-paste --watch cliphist store")
	hl.exec_cmd("spotifyd")
	hl.exec_cmd("tuflcd login") -- cooler LCD, if "Start at login" is on in its menu
	hl.exec_cmd("easyeffects -w")
	hl.exec_cmd("hyprctl setcursor Bibata-Modern-Ice")
end)
