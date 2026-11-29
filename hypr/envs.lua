-- Set personal environment overrides before the rest of Hyprland starts.

hl.env("XCURSOR_SIZE", "24")

-- Hyprland does not inherit variables exported by interactive Bash startup
-- files. Define this in the compositor environment for launched processes.
-- Paths match bash/my_environment and stay relative to HOME, so the same
-- layout works on Arch and WSL2.
local home = os.getenv("HOME")
if home then
  local git_home = home .. "/git"
  local dot_home = git_home .. "/dotfiles"

  hl.env("BBHOME", home .. "/bb")
  hl.env("CFGHOME", home .. "/.config")
  hl.env("SESSION_BINDINGS_HOME", home .. "/.config/session_bindings")
  hl.env("GITHOME", git_home)
  hl.env("GITPATH", git_home)
  hl.env("DOTHOME", dot_home)
  hl.env("BASHHOME", dot_home .. "/bash")
  hl.env("BINHOME", dot_home .. "/bash/bin")
  hl.env("NVIMHOME", git_home .. "/nvim.traap")
  hl.env("SOUPHOME", home .. "/soup")
  hl.env("SSHHOME", git_home .. "/ssh")
  hl.env("VIMHOME", git_home .. "/vim")
  hl.env("WIKIHOME", git_home .. "/wiki")
  hl.env("WORKHOME", home .. "/gitea")
  hl.env("YOUTUBEHOME", git_home .. "/youtube")
end
