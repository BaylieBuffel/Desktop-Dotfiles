-- Minimal Hyprland config for a desktop PC (CachyOS)
-- Docs: https://wiki.hypr.land/configuring/
--
-- Each section lives in its own file next to this one:
--   programs.lua   terminal / launcher names (shared by the others)
--   monitors.lua   displays
--   env.lua        environment variables
--   autostart.lua  programs started with Hyprland
--   looks.lua      gaps, borders, rounding, animations
--   input.lua      keyboard, mouse, touchpad, gestures
--   keys.lua       keybinds
--   rules.lua      window rules

require("monitors")
require("env")
require("autostart")
require("looks")
require("input")
require("keys")
require("rules")
