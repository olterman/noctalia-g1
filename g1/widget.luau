--!nonstrict
-- G1 bar widget: CPU temperature, click for fan/RGB controls.

local state = noctalia.state.get("g1_state") or { ok = false }

local function number(value)
  return tonumber(value) or 0
end

local function queueRefresh()
  local seq = (tonumber(noctalia.state.get("g1_seq")) or 0) + 1
  noctalia.state.set("g1_seq", seq)
  noctalia.state.set("g1_command", { action = "refresh", seq = seq })
end

local function render()
  local available = state.ok == true
  local cpu = available and tonumber(state.cpu_temp) or nil
  local color = "on_surface"
  if cpu ~= nil then
    if cpu >= 90 then
      color = "error"
    elseif cpu >= 75 then
      color = "tertiary"
    end
  end

  local children = {
    ui.glyph({ name = "temperature", size = 16, color = color }),
    ui.label({
      text = cpu ~= nil and (tostring(math.floor(cpu)) .. "°") or "--",
      fontWeight = "bold",
      color = color,
    }),
  }

  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({ gap = 4, align = "center" }, children))

  if available then
    barWidget.setTooltip(string.format(
      "G1 · CPU %d°C · PD %d°C · intake %d RPM · radiator %d RPM",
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

render()
