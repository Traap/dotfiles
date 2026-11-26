-- Override Omarchy keybindings with personal launchers and window controls.

-- {{{ Local lua functions

local vars = require("hypr.vars")

local function unbind(keys)
  hl.unbind(keys)
end

local function bind(keys, description, dispatcher)
  unbind(keys)
  o.bind(keys, description, dispatcher)
end

local function bind_dispatch(keys, description, ...)
  unbind(keys)
  for _, dispatcher in ipairs({ ... }) do
    o.bind(keys, description, dispatcher)
  end
end

-- Foot paints an opaque background when the client is told it is fullscreen.
-- Cover the screen in Hyprland and leave the client windowed so alpha stays.
local function bind_opacity(keys, description)
  unbind(keys)
  hl.bind(keys, function()
    local window = hl.get_active_window()
    local class = window and window.class or ""
    if class == "foot" or class == "footclient" then
      local target = { window = "address:" .. window.address }
      if (window.fullscreen or 0) == 2 then
        target.internal = 0
        target.client = 0
      else
        target.internal = 2
        target.client = 0
      end
      hl.dispatch(hl.dsp.window.fullscreen_state(target))
    else
      hl.dispatch(hl.dsp.window.fullscreen({ mode = "fullscreen" }))
    end
  end, { description = description })
end

-- -------------------------------------------------------------------------- }}}
-- {{{ Launch applications.

bind("SUPER + N", "File Manager", vars.file_manager)

bind("SUPER + P", "1 Password", vars.password_manager)

bind("SUPER + Q", "Kill all", hl.dsp.window.close())

bind("SUPER + RETURN", "Terminal", vars.terminal)

bind_opacity("SUPER + F", "Full screen")

-- Hyprland physical keycode for the / key.
unbind("SUPER + code:61")
unbind("SUPER + ALT + code:61")

-- Don't use
unbind("SUPER + SPACE")

bind("SUPER + S", "Screenshot", "omarchy-capture-screenshot")

bind("SUPER + SHIFT + T", "Teams", 'omarchy-launch-or-focus-webapp Teams "https://teams.microsoft.com/v2/"')

bind("SUPER + T", "Outlook", 'omarchy-launch-or-focus-webapp Outlook "https://outlook.office365.com/mail"')

bind("SUPER + V", "OBS", "obs")

bind("SUPER + W", "Browser", vars.browser)

bind("SUPER + CTRL + R", "Hyprland reload", "hyprctl reload")

bind("SUPER + CTRL + W", "Browser (private)", vars.browser .. " --private")

bind("SUPER + SHIFT + M", "Menu", "omarchy-menu")

-- Replace Omarchy's default notification dismissal binding.
bind("ALT + comma", "Tensaku", "tensaku")

-- -------------------------------------------------------------------------- }}}
-- {{{ Toggle tmux sessions.

local session_bindings_home = os.getenv("SESSION_BINDINGS_HOME")
if not session_bindings_home then
  local config_home = os.getenv("XDG_CONFIG_HOME")
  local home = os.getenv("HOME")
  if not config_home and home then
    config_home = home .. "/.config"
  end
  if config_home then
    session_bindings_home = config_home .. "/session_bindings"
  end
end

if session_bindings_home then
  local session_bindings = session_bindings_home .. "/hypr.lua"
  -- Keep machine- or project-specific tmux session bindings outside dotfiles.
  if o.cmd_present(session_bindings) then
    dofile(session_bindings)
  end
else
  print("WARNING: Unable to locate the session bindings directory.")
end

-- ------------------------------------------------------------------------- }}}
-- {{{ Hide/unhide active workspace.

unbind("ALT + A")
hl.bind("ALT + A", function()
  local magic = hl.get_workspace("special:magic")

  -- Reuse one special workspace as a quick hide/unhide target.
  if magic and magic.windows > 0 then
    hl.dispatch(hl.dsp.workspace.toggle_special("magic"))
  else
    hl.dispatch(hl.dsp.window.move({ workspace = "special:magic", follow = false }))
  end
end, { description = "Toggle Workspace" })

-- ------------------------------------------------------------------------- }}}
-- {{{ Vim-style directional focus movement.

bind_dispatch("ALT + H", "Move focus left", hl.dsp.focus({ direction = "l" }))

bind_dispatch("ALT + J", "Move focus down", hl.dsp.focus({ direction = "d" }))

bind_dispatch("ALT + K", "Move focus up", hl.dsp.focus({ direction = "u" }))

bind_dispatch("ALT + L", "Move focus right", hl.dsp.focus({ direction = "r" }))

-- ------------------------------------------------------------------------- }}}
-- {{{ Move active window between monitors/workspaces.

bind_dispatch("ALT + SHIFT + H", "Move active left", hl.dsp.window.move({ direction = "l" }))

bind_dispatch("ALT + SHIFT + J", "Move active down", hl.dsp.window.move({ direction = "d" }))

bind_dispatch("ALT + SHIFT + K", "Move active up", hl.dsp.window.move({ direction = "u" }))

bind_dispatch("ALT + SHIFT + L", "Move active right", hl.dsp.window.move({ direction = "r" }))

-- ------------------------------------------------------------------------- }}}
-- {{{ Move window silently to workspace.

for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  unbind("SUPER + SHIFT + ALT + " .. key)
  unbind("SUPER + ALT + " .. key)
  hl.bind(
    "SUPER + ALT + " .. key,
    hl.dsp.window.move({ workspace = tostring(workspace), follow = false }),
    { description = "Silently move to workspace " .. workspace }
  )
end

-- ------------------------------------------------------------------------- }}}
-- {{{ Resize active window.

bind_dispatch(
  "SUPER + SHIFT + H",
  "Resize active left",
  hl.dsp.window.resize({ x = -15, y = 0, relative = true })
)

bind_dispatch(
  "SUPER + SHIFT + J",
  "Resize active right",
  hl.dsp.window.resize({ x = 0, y = 15, relative = true })
)

bind_dispatch(
  "SUPER + SHIFT + K",
  "Resize active up",
  hl.dsp.window.resize({ x = 0, y = -15, relative = true })
)

bind_dispatch(
  "SUPER + SHIFT + L",
  "Resize active down",
  hl.dsp.window.resize({ x = 15, y = 0, relative = true })
)

-- ------------------------------------------------------------------------- }}}
-- {{{ Toggle the dock.

-- Enable and disable the plugin only. Dock visibility stays whatever
-- shell.json already says, including "hidden".
--
-- Super+Slash and Super+Alt+Space open the dock's app grid. That grid is
-- part of the dock plugin, so while the plugin is off both chords open the
-- Apps menu, which lists applications without the dock.
local function dock_plugin_disabled()
  local home = os.getenv("HOME") or ""
  local file = io.open(home .. "/.config/omarchy/shell.json", "r")
  if not file then
    return false
  end
  local text = file:read("*a") or ""
  file:close()
  local list = text:match('"disabledPlugins"%s*:%s*%[([^%]]*)%]')
  return list ~= nil and list:find('"omarchy%.dock"', 1) ~= nil
end

local function bind_apps_key(disabled)
  if disabled then
    bind("SUPER + SLASH", "Launch apps", { menu = "apps" })
    bind("SUPER + ALT + SPACE", "Apps", { menu = "apps" })
  else
    bind("SUPER + SLASH", "Launch apps", { ipc = "omarchy.dock.apps" })
    bind("SUPER + ALT + SPACE", "Apps", { ipc = "omarchy.dock.apps" })
  end
end

bind_apps_key(dock_plugin_disabled())

bind("SUPER + D", "Toggle dock", function()
  local disable = not dock_plugin_disabled()
  bind_apps_key(disable)
  if disable then
    hl.exec_cmd("omarchy plugin disable omarchy.dock")
  else
    hl.exec_cmd("omarchy plugin enable omarchy.dock")
  end
end)

-- ------------------------------------------------------------------------- }}}
