--!nonstrict
-- Control-center [[shortcut]] entry: a quick tile in the dashboard.
--
--   click        connect / disconnect
--   right-click  open the Mullvad panel (location picker)
--
-- Add it with `[[control_center.shortcuts]] type = "fool/mullvad:toggle"`.

local mullvad = require("./mullvad.luau")

local status = noctalia.state.get(mullvad.STATUS_KEY) or mullvad.emptyStatus("unavailable", "waiting for service")

local function render()
  local state = status.state
  local label = "VPN"
  if state == "connected" then
    -- Country code from the relay name ("ch-zrh-wg-403" -> "CH") keeps the tile short.
    local code = string.match(status.hostname, "^(%a%a)%-")
    label = code and ("VPN " .. string.upper(code)) or "VPN on"
  elseif state == "connecting" or state == "disconnecting" then
    label = mullvad.LABEL[state]
  elseif state == "error" then
    label = "VPN blocked"
  elseif state == "unavailable" then
    label = "VPN n/a"
  end
  shortcut.setLabel(label)
  shortcut.setIcon("shield-check", "shield-off")
  shortcut.setActive(mullvad.isUp(state))
  shortcut.setEnabled(state ~= "unavailable")
end

noctalia.state.watch(mullvad.STATUS_KEY, function(value)
  if type(value) == "table" then
    status = value
  else
    status = mullvad.emptyStatus("unavailable", "service stopped")
  end
  render()
end)

render()

function onClick()
  mullvad.toggle(status)
end

function onRightClick()
  noctalia.togglePanel("fool/mullvad:panel")
end
