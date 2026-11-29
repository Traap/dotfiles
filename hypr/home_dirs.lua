-- Read bash/home-dirs into absolute paths. The file is the directory layout
-- for Bash and Hyprland, including WSL2, so the paths stay relative to HOME.

local function shell_quote(path)
  return "'" .. path:gsub("'", "'\\''") .. "'"
end

local function read_line(command)
  local pipe = io.popen(command)
  if not pipe then
    return nil
  end
  local line = pipe:read("*l")
  pipe:close()
  if line == nil or line == "" then
    return nil
  end
  return line
end

local function directory_of(path)
  return path:match("^(.*)/[^/]+$")
end

local function home_dirs_file()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    source = source:sub(2)
  end

  local hypr_dir = directory_of(source)
  local real_hypr = hypr_dir and read_line("readlink -f -- " .. shell_quote(hypr_dir))
  local repo = directory_of(real_hypr or hypr_dir or "")
  local candidates = {}
  if repo then
    candidates[#candidates + 1] = repo .. "/bash/home-dirs"
  end

  local home = os.getenv("HOME")
  if home and home ~= "" then
    candidates[#candidates + 1] = home .. "/git/dotfiles/bash/home-dirs"
  end

  for _, path in ipairs(candidates) do
    local file = io.open(path, "r")
    if file then
      file:close()
      return path
    end
  end

  error("bash/home-dirs was not found")
end

local function unquote(value)
  if value:sub(1, 1) == '"' and value:sub(-1) == '"' then
    return value:sub(2, -2)
  end
  error("home-dirs assignments must use double quotes: " .. value)
end

local function assignment(line)
  local name, raw = line:match("^%s*export%s+([A-Za-z_][%w_]*)=(.+)%s*$")
  if not name then
    name, raw = line:match("^%s*([A-Za-z_][%w_]*)=(.+)%s*$")
  end
  return name, raw
end

local function load(home)
  home = home or os.getenv("HOME")
  if not home or home == "" then
    error("HOME is required to load bash/home-dirs")
  end
  if home:find("%.%.") or home:find("\\") or home:find("^%a:") then
    error("HOME must be a POSIX path")
  end

  local dirs = { HOME = home }
  for line in io.lines(home_dirs_file()) do
    if not line:match("^%s*#") and not line:match("^%s*$") then
      local name, raw = assignment(line)
      if not name then
        error("home-dirs: bad line: " .. line)
      end
      raw = unquote(raw)
      if raw:find("%$%(") or raw:find("`") or raw:find(";") or raw:find("%.%.") or raw:find("\\") then
        error("home-dirs: " .. name .. " must stay a home-relative assignment")
      end

      local value = raw:gsub("%${([A-Za-z_][%w_]*)}", function(ref)
        local resolved = dirs[ref]
        if not resolved then
          error("home-dirs: " .. name .. " references unset " .. ref)
        end
        return resolved
      end)
      if value:find("%$") then
        error("home-dirs: unresolved reference in " .. name)
      end

      dirs[name] = value
    end
  end

  dirs.HOME = nil
  return dirs
end

return load
