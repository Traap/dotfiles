-- Keep workspaces persistent and assign them to connected monitors.

local vars = require("hypr.vars")

local launch_on_empty = {
  ["1"] = vars.webapp .. ' "https://app.hey.com"',
  ["2"] = vars.file_manager,
  ["3"] = vars.office,
  ["4"] = vars.terminal .. " -e btop",
  ["5"] = "code-insiders",
  ["6"] = vars.bin_home .. "/toggler Daryn",
  ["7"] = {
    vars.webapp .. ' "https://teams.microsoft.com/v2/"',
    vars.webapp .. ' "https://owa.ventura.org"',
  },
  ["8"] = vars.browser .. " --new-window https://www.github.com/Traap/",
  ["9"] = vars.webapp .. ' "https://www.kingjamesbibleonline.org"',
  ["10"] = vars.webapp .. ' "https://chatgpt.com"',
}

local function workspace_rule(spec)
  spec.persistent = true
  hl.workspace_rule(spec)
end

local function workspace_monitors()
  local listed = hl.get_monitors()
  if type(listed) ~= "table" or getmetatable(listed) ~= nil then
    return {}
  end

  local monitors_by_identity = {}
  local duplicate_outputs = {}
  for _, monitor in ipairs(listed) do
    if not monitor.is_mirror then
      local identity = monitor.name
      if monitor.serial and monitor.serial ~= "" then
        identity = table.concat({
          monitor.make or "",
          monitor.model or "",
          monitor.serial,
        }, "\0")
      end

      local current = monitors_by_identity[identity]
      if not current then
        monitors_by_identity[identity] = monitor
      elseif monitor.name == "DP-4"
        or (current.name ~= "DP-4" and monitor.focused and not current.focused)
      then
        duplicate_outputs[#duplicate_outputs + 1] = current
        monitors_by_identity[identity] = monitor
      else
        duplicate_outputs[#duplicate_outputs + 1] = monitor
      end
    end
  end

  local monitors = {}
  for _, monitor in pairs(monitors_by_identity) do
    monitors[#monitors + 1] = monitor
  end

  table.sort(monitors, function(left, right)
    local left_id = tonumber(left.id) or math.huge
    local right_id = tonumber(right.id) or math.huge
    if left_id ~= right_id then
      return left_id < right_id
    end
    return left.name < right.name
  end)

  return monitors, duplicate_outputs
end

local function assign_workspaces()
  local monitors, duplicate_outputs = workspace_monitors()
  for _, monitor in ipairs(duplicate_outputs) do
    hl.monitor({ output = monitor.name, disabled = true })
  end

  local primary = monitors[1]
  local secondary = monitors[2]

  if primary and primary.name == "DP-4" and primary.serial == "509RMKUMK605" then
    hl.monitor({
      output = primary.name,
      mode = "5120x2160@165",
      position = "0x0",
      scale = 1,
    })
  end

  for id = 1, 10 do
    local target = secondary and id > 5 and secondary or primary
    local spec = { workspace = tostring(id) }
    if target then
      spec.monitor = target.name
    end
    workspace_rule(spec)

    if target then
      local workspace = hl.get_workspace(tostring(id))
      if workspace and (not workspace.monitor or workspace.monitor.name ~= target.name) then
        hl.dispatch(hl.dsp.workspace.move({
          workspace = tostring(id),
          monitor = target.name,
        }))
      end
    end
  end
end

for workspace = 1, 10 do
  workspace_rule({ workspace = tostring(workspace) })
end

local monitor_assignment_pending = false

local function schedule_workspace_assignment()
  if monitor_assignment_pending then
    return
  end

  monitor_assignment_pending = true
  hl.timer(function()
    monitor_assignment_pending = false
    assign_workspaces()
  end, { timeout = 100, type = "oneshot" })
end

hl.on("hyprland.start", assign_workspaces)
hl.on("config.reloaded", schedule_workspace_assignment)
hl.on("monitor.added", schedule_workspace_assignment)
hl.on("monitor.removed", schedule_workspace_assignment)

local launch_pending = {}

local function launch_on_workspace(workspace, command)
  hl.exec_cmd("[workspace " .. workspace .. " silent] " .. command)
end

local function launch_active_workspace_if_empty()
  local workspace = hl.get_active_workspace()
  if not workspace or not workspace.is_empty then
    return
  end

  local id = tostring(workspace.id)
  local command = launch_on_empty[id]
  if not command or launch_pending[id] then
    return
  end

  launch_pending[id] = true
  if type(command) == "table" then
    for _, cmd in ipairs(command) do
      launch_on_workspace(id, cmd)
    end
  else
    launch_on_workspace(id, command)
  end
  hl.timer(function()
    launch_pending[id] = nil
  end, { timeout = 3000, type = "oneshot" })
end

hl.on("hyprland.start", launch_active_workspace_if_empty)
hl.on("workspace.active", launch_active_workspace_if_empty)
hl.on("config.reloaded", launch_active_workspace_if_empty)
