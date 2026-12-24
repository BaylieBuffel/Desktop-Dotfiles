---- INPUT ----
hl.config({
  input = {
    kb_layout = "us",
    follow_mouse = 1,
    touchpad = { natural_scroll = false },
    accel_profile = "flat"
  },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
