--!nonstrict
-- Background poller/command runner for the G1 plugin.

local lastSeq = 0
local refreshing = false

local function quote(value)
  return "'" .. tostring(value):gsub("'", "'\\''") .. "'"
end

local function defaultHelper()
  local ok, home = pcall(function()
    return os.getenv("HOME")
  end)
  if ok and type(home) == "string" and home ~= "" then
    return home .. "/.local/bin/g1ec-bar"
  end
  return "g1ec-bar"
end

local function helper()
  local configured = noctalia.getConfig("helper_path")
  if type(configured) == "string" and configured ~= "" then
    return configured
  end
  return defaultHelper()
end

local function helperCommand()
  return quote(helper())
end

local function publish(state)
  noctalia.state.set("g1_state", state)
end

local function refresh()
  if refreshing then
    return
  end
  refreshing = true

  local started = noctalia.runAsync(helperCommand() .. " state", function(result)
    refreshing = false
    local output = result and result.stdout or ""
    local decoded, decodeError = noctalia.json.decode(output)
    if type(decoded) == "table" then
      if decoded.ok == false then
        publish(decoded)
      elseif result and result.exitCode == 0 then
        publish(decoded)
      else
        publish({
          ok = false,
          error = (result and result.stderr ~= "" and result.stderr)
            or decoded.error
            or "g1ec-bar failed",
        })
      end
    else
      publish({
        ok = false,
        error = (result and result.stderr ~= "" and result.stderr)
          or decodeError
          or "invalid response from g1ec-bar",
      })
    end
  end, 3500)

  if not started then
    refreshing = false
    publish({ ok = false, error = "could not start g1ec-bar" })
  end
end

local function execute(command)
  local action = command.action
  if action == "refresh" then
    refresh()
    return
  end

  local line
  if action == "mode" then
    local mode = tostring(command.mode or "auto")
    if mode ~= "auto" and mode ~= "smart" and mode ~= "boost" then
      return
    end
    line = helperCommand() .. " set-mode " .. quote(mode)
  elseif action == "fan" then
    local fan = tonumber(command.fan) or 1
    if fan ~= 1 and fan ~= 2 then
      return
    end
    if command.auto == true then
      line = helperCommand() .. " set-fan " .. tostring(fan) .. " auto"
    else
      local duty = math.floor(tonumber(command.duty) or 50)
      duty = math.max(0, math.min(100, duty))
      line = helperCommand() .. " set-fan " .. tostring(fan) .. " " .. tostring(duty)
    end
  elseif action == "rgb" then
    line = helperCommand() .. " set-rgb " .. (command.on == true and "on" or "off")
  end

  if line then
    noctalia.runAsync(line, function(_result)
      refresh()
    end, 3000)
  end
end

local function intervalMilliseconds()
  local seconds = tonumber(noctalia.getConfig("refresh_interval")) or 2
  seconds = math.max(1, math.min(10, seconds))
  return math.floor(seconds * 1000)
end

refresh()
noctalia.setUpdateInterval(intervalMilliseconds())

function update()
  local command = noctalia.state.get("g1_command")
  local seq = type(command) == "table" and tonumber(command.seq) or 0
  if type(command) == "table" and seq ~= lastSeq then
    lastSeq = seq
    execute(command)
  else
    refresh()
  end
end

function onConfigChanged()
  noctalia.setUpdateInterval(intervalMilliseconds())
  refresh()
end
