--!nonstrict
-- Bar [[widget]] entry: a shield glyph whose colour follows the tunnel state.
--
--   click        open the Mullvad panel (connect/disconnect + location picker)
--   right-click  connect / disconnect straight away
--   hover        tooltip with relay, location, and exit IP

local mullvad = require("./mullvad.luau")

local status = noctalia.state.get(mullvad.STATUS_KEY) or mullvad.emptyStatus("unavailable", "waiting for service")

local function tooltipRows()
  local rows = { { "Mullvad", mullvad.LABEL[status.state] or status.state } }
  if status.hostname ~= "" then
    table.insert(rows, { "Relay", status.hostname })
  end
  local place = mullvad.place(status)
  if place ~= "" then
    table.insert(rows, { "Location", place })
  end
  if status.ipv4 ~= "" then
    table.insert(rows, { "Exit IP", status.ipv4 })
  end
  if status.message ~= "" then
    table.insert(rows, { "Detail", status.message })
  end
  return rows
end

local function render()
  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({ align = "center", justify = "center" }, {
    ui.glyph({
      name = mullvad.GLYPH[status.state] or "shield",
      size = 18,
      color = mullvad.COLOR[status.state] or "on_surface_variant",
    }),
  }))
  barWidget.setTooltip(tooltipRows())
end

noctalia.state.watch(mullvad.STATUS_KEY, function(value)
  if type(value) == "table" then
    status = value
  else
    status = mullvad.emptyStatus("unavailable", "service stopped")
  end
  render()
end)

function update()
  -- All changes arrive through the state watch; tick rarely.
  noctalia.setUpdateInterval(60000)
  render()
end

function onClick()
  noctalia.togglePanel("fool/mullvad:panel")
end

function onRightClick()
  mullvad.toggle(status)
end

-- `noctalia msg plugin fool/mullvad:bar focused toggle|connect|disconnect|panel`
function onIpc(event)
  if event == "toggle" then
    mullvad.toggle(status)
  elseif event == "connect" then
    mullvad.action({ "connect" }, "connect")
  elseif event == "disconnect" then
    mullvad.action({ "disconnect" }, "disconnect")
  elseif event == "panel" then
    noctalia.togglePanel("fool/mullvad:panel")
  end
end
