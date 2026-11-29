-- Set personal environment overrides before the rest of Hyprland starts.

hl.env("XCURSOR_SIZE", "24")

-- Hyprland does not inherit variables exported by interactive Bash startup
-- files. Publish bash/home-dirs into the compositor environment.
local home_dirs = require("hypr.home_dirs")
for name, value in pairs(home_dirs()) do
  hl.env(name, value)
end
