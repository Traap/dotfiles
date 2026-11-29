-- Shared command and path defaults for personal Hyprland modules.

local home_dirs = require("hypr.home_dirs")()
local hypr_dir = home_dirs.CFGHOME .. "/hypr"

return {
  bin_home = home_dirs.BINHOME,
  browser = "google-chrome-stable",
  editor = os.getenv("EDITOR") or "nvim",
  file_manager = "folio",
  hypr_dir = hypr_dir,
  local_bin = (os.getenv("HOME") or "") .. "/.local/bin",
  office = "libreoffice",
  terminal = os.getenv("TERMINAL") or "foot",
  webapp = "omarchy-launch-webapp",
  edge_webapp = hypr_dir .. "/scripts/omarchy-launch-edge-webapp",
  password_manager = "1password",
}
