--!nonstrict
-- G1 control panel: temps, Auto/Smart/Boost, per-fan manual duty, RGB.

local state = noctalia.state.get("g1_state") or { ok = false }

local function boolean(value)
  return value == true or value == "true"
end

local function number(value, fallback)
  local parsed = tonumber(value)
  if parsed == nil then
    return fallback
  end
  return parsed
end

local function queue(command)
  local seq = (tonumber(noctalia.state.get("g1_seq")) or 0) + 1
  noctalia.state.set("g1_seq", seq)
  command.seq = seq
  noctalia.state.set("g1_command", command)
end

local function setMode(mode)
  state.mode = mode
  queue({ action = "mode", mode = mode })
  render()
end

local function setDuty(fan, value)
  local manual = fan == 1 and state.fan1_manual == true
    or fan == 2 and state.fan2_manual == true
  if not manual then
    return
  end
  local duty = math.max(0, math.min(100, math.floor(number(value, 50))))
  if fan == 1 then
    state.fan1_duty = duty
  else
    state.fan2_duty = duty
  end
  queue({ action = "fan", fan = fan, duty = duty })
end

local function setManual(fan, enabled)
  local duty = fan == 1 and number(state.fan1_duty, 50) or number(state.fan2_duty, 50)
  if duty < 1 then
    duty = 50
  end
  duty = math.max(1, math.min(100, math.floor(duty)))
  if fan == 1 then
    state.fan1_manual = enabled
    state.fan1_duty = duty
  else
    state.fan2_manual = enabled
    state.fan2_duty = duty
  end
  if enabled then
    queue({ action = "fan", fan = fan, duty = duty })
  else
    queue({ action = "fan", fan = fan, auto = true })
  end
  render()
end

local function setRgb(enabled)
  state.rgb = enabled
  queue({ action = "rgb", on = enabled })
  render()
end

local function modeButton(label, value)
  return ui.button({
    text = label,
    flexGrow = 1,
    controlSize = "sm",
    variant = state.mode == value and "primary" or "outline",
    onClick = function()
      setMode(value)
    end,
  })
end

local function fanHint(fan)
  local duty = fan == 1 and number(state.fan1_duty, 0) or number(state.fan2_duty, 0)
  local mode = state.mode or "auto"
  if mode == "smart" then
    return string.format("Smart · %d%%", duty)
  elseif mode == "boost" then
    return "Boost · 100%"
  end
  return "Auto · board curve"
end

local function fanSection(fan, label)
  local manual = fan == 1 and state.fan1_manual == true
    or fan == 2 and state.fan2_manual == true
  local duty = fan == 1 and number(state.fan1_duty, 50) or number(state.fan2_duty, 50)
  local rpm = fan == 1 and number(state.fan1_rpm, 0) or number(state.fan2_rpm, 0)

  local control
  if manual then
    control = ui.slider({
      key = "fan-" .. tostring(fan) .. "-duty",
      min = 1,
      max = 100,
      step = 5,
      value = duty,
      onChange = function(value)
        setDuty(fan, value)
      end,
    })
  else
    control = ui.label({
      text = fanHint(fan),
      fontSize = 10,
      color = "on_surface_variant",
    })
  end

  return ui.column({ gap = 6 }, {
    ui.row({ align = "center", gap = 8 }, {
      ui.label({
        text = label,
        fontWeight = "bold",
        color = "on_surface",
        flexGrow = 1,
      }),
      ui.label({
        text = string.format("%d RPM", rpm),
        fontSize = 11,
        color = "on_surface_variant",
      }),
      ui.label({
        text = "Manual",
        fontSize = 10,
        color = "on_surface_variant",
      }),
      ui.toggle({
        key = "fan-" .. tostring(fan) .. "-manual",
        checked = manual,
        onChange = function(value)
          setManual(fan, boolean(value))
        end,
      }),
    }),
    control,
  })
end

function render()
  local available = state.ok == true
  local cpu = number(state.cpu_temp, 0)
  local pd = number(state.pd_temp, 0)

  local children = {
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "temperature", color = "primary", size = 18 }),
      ui.column({ gap = 2, flexGrow = 1 }, {
        ui.label({
          text = "G1 Fan Control",
          fontSize = 16,
          fontWeight = "bold",
          color = "on_surface",
        }),
        ui.label({
          text = "TECNO MEGA MINI GAMING G1",
          fontSize = 9,
          color = "on_surface_variant",
        }),
      }),
    }),
  }

  if not available then
    table.insert(children, ui.label({
      text = "g1ecd is not running",
      color = "error",
      fontSize = 12,
    }))
    table.insert(children, ui.label({
      text = tostring(state.error or "Start the g1ecd service, then press Retry."),
      color = "on_surface_variant",
      fontSize = 10,
      maxLines = 3,
    }))
    table.insert(children, ui.button({
      text = "Retry",
      glyph = "refresh",
      variant = "outline",
      onClick = function()
        queue({ action = "refresh" })
      end,
    }))
  else
    table.insert(children, ui.row({ gap = 18, align = "center" }, {
      ui.label({
        text = string.format("CPU %d°C", cpu),
        fontWeight = "bold",
        color = cpu >= 90 and "error" or (cpu >= 75 and "tertiary" or "on_surface"),
      }),
      ui.label({
        text = string.format("PD %d°C", pd),
        color = "on_surface_variant",
      }),
    }))

    if state.failsafe == true then
      table.insert(children, ui.label({
        text = "Thermal failsafe: both fans at 100%",
        color = "error",
        fontSize = 11,
      }))
    end

    table.insert(children, ui.row({ gap = 6 }, {
      modeButton("Auto", "auto"),
      modeButton("Smart", "smart"),
      modeButton("Boost", "boost"),
    }))

    table.insert(children, ui.separator({ spacing = 2 }))
    table.insert(children, fanSection(1, "Intake"))
    table.insert(children, fanSection(2, "Radiator"))
    table.insert(children, ui.separator({ spacing = 2 }))

    table.insert(children, ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = "bulb", color = "primary", size = 16 }),
      ui.label({
        text = "Case lighting",
        flexGrow = 1,
        color = "on_surface",
      }),
      ui.toggle({
        key = "rgb-toggle",
        checked = state.rgb == true,
        onChange = function(value)
          setRgb(boolean(value))
        end,
      }),
    }))

    table.insert(children, ui.label({
      text = "Auto = board curve · Smart = software curve · Boost = 100%",
      fontSize = 9,
      color = "on_surface_variant",
      maxLines = 2,
    }))
  end

  panel.render(ui.column({ flexGrow = 1, gap = 12 }, children))
end

function onOpen(_context)
  queue({ action = "refresh" })
  render()
end

noctalia.state.watch("g1_state", function(value)
  if type(value) == "table" then
    state = value
    render()
  end
end)

render()
