--!nonstrict
-- G1 bar widget: CPU temperature, click for fan/RGB controls.

local state = noctalia.state.get("g1_state") or { ok = false }

local function number(value)
  return tonumber(value) or 0
end

local function displayMode()
  local mode = noctalia.getConfig("display_mode")
  if mode == "cpu" or mode == "pd" or mode == "max" or mode == "both" then
    return mode
  end
  return "max"
end

local function formatRpm(rpm)
  if rpm >= 1000 then
    return string.format("%.1fk", rpm / 1000)
  end
  return tostring(rpm)
end

local function queueRefresh()
  local seq = (tonumber(noctalia.state.get("g1_seq")) or 0) + 1
  noctalia.state.set("g1_seq", seq)
  noctalia.state.set("g1_command", { action = "refresh", seq = seq })
end

local function render()
  local available = state.ok == true
  local cpu = available and tonumber(state.cpu_temp) or nil
  local pd = available and tonumber(state.pd_temp) or nil
  local control = math.max(cpu or 0, pd or 0)
  local color = "on_surface"
  if control >= 90 then
    color = "error"
  elseif control >= 75 then
    color = "tertiary"
  end

  local mode = displayMode()
  local text = "--"
  if mode == "both" then
    if cpu ~= nil and pd ~= nil then
      text = string.format("%d/%d°", math.floor(cpu), math.floor(pd))
    elseif cpu ~= nil then
      text = string.format("%d/--°", math.floor(cpu))
    elseif pd ~= nil then
      text = string.format("--/%d°", math.floor(pd))
    end
  elseif mode == "pd" then
    text = pd ~= nil and (tostring(math.floor(pd)) .. "°") or "--"
  elseif mode == "cpu" then
    text = cpu ~= nil and (tostring(math.floor(cpu)) .. "°") or "--"
  else
    text = (cpu ~= nil or pd ~= nil) and (tostring(math.floor(control)) .. "°") or "--"
  end

  local children = {
    ui.glyph({ name = "temperature", size = 16, color = color }),
    ui.label({
      text = text,
      fontWeight = "bold",
      color = color,
    }),
  }

  if noctalia.getConfig("show_fan_speeds") == true and available then
    local fan1 = number(state.fan1_rpm)
    local fan2 = number(state.fan2_rpm)
    local smartCurve = state.mode == "smart"
      and state.fan1_manual ~= true
      and state.fan2_manual ~= true
    local fanText = smartCurve
      and formatRpm(fan1)
      or (formatRpm(fan1) .. "/" .. formatRpm(fan2))

    table.insert(children, ui.glyph({
      name = "propeller",
      size = 14,
      color = "on_surface_variant",
    }))
    table.insert(children, ui.label({
      text = fanText,
      fontSize = 11,
      color = "on_surface_variant",
    }))
  end

  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({ gap = 4, align = "center" }, children))

  if available then
    barWidget.setTooltip(string.format(
      "G1 · CPU %d°C · USB-C PD %d°C · intake %d RPM · radiator %d RPM",
      number(state.cpu_temp), number(state.pd_temp),
      number(state.fan1_rpm), number(state.fan2_rpm)))
  else
    barWidget.setTooltip("G1: g1ecd is not running")
  end
end

noctalia.state.watch("g1_state", function(value)
  if type(value) == "table" then
    state = value
    render()
  end
end)

function update()
  render()
end

function onClick()
  noctalia.togglePanel("olterman/g1:panel")
end

function onRightClick()
  queueRefresh()
end

function onConfigChanged()
  render()
end

render()
