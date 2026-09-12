-- Dashboard tabs for the top strip.
--
-- Renders the control center's tab list as a row of icon buttons. Resting the
-- pointer on a tab opens the dashboard on that tab (a short dwell stops every
-- tab from flashing past while sweeping across the row); clicking opens it at
-- once. Once open, the card keeps Noctalia's normal behaviour: it stays until
-- you click elsewhere or press Escape. The card itself runs with
-- `[control_center] sidebar = "none"`, so this row is its only tab bar.
--
-- Settings (plugin.toml): `tabs` as "<context>=<glyph>" entries, `dwell_ms`.

local tabs = {}
for _, entry in ipairs(noctalia.getConfig("tabs") or {}) do
  local context, glyph = string.match(entry, "^%s*([%w%-]+)%s*=%s*([%w%-]+)%s*$")
  if context ~= nil then
    table.insert(tabs, { context = context, glyph = glyph })
  else
    noctalia.log("dashboard: ignoring malformed tab entry '" .. tostring(entry) .. "'")
  end
end

local dwellMs = tonumber(noctalia.getConfig("dwell_ms")) or 120
local idleIntervalMs = 60000
local pollIntervalMs = 40

local active = nil -- context of the tab last opened from here
local pending = nil -- context the pointer is resting on, waiting for the dwell
local pendingSince = 0

local render

local function openTab(context)
  active = context
  render()
  -- `panel-open` (not toggle): repeated hovers never close the card, and a
  -- different context switches the open card to that tab.
  noctalia.runAsync({ "noctalia", "msg", "panel-open", "control-center", context }, function(result)
    if result.exitCode ~= 0 then
      noctalia.log("dashboard: panel-open " .. context .. " failed: " .. tostring(result.stderr))
    end
  end)
end

local function tabLabel(context)
  local label = noctalia.tr("tab." .. context)
  if label == nil or label == "" or label == "tab." .. context then
    return context
  end
  return label
end

function onTabHover(state, key)
  if state == "true" then
    if dwellMs <= 0 then
      openTab(key)
      return
    end
    pending = key
    pendingSince = noctalia.nowMs()
    noctalia.setUpdateInterval(pollIntervalMs)
  elseif pending == key then
    pending = nil
  end
end

render = function()
  local items = {}
  for _, tab in ipairs(tabs) do
    table.insert(items, ui.button({
      key = tab.context,
      glyph = tab.glyph,
      glyphSize = 20,
      variant = "ghost",
      selected = active == tab.context,
      tooltip = tabLabel(tab.context),
      onHover = "onTabHover",
      onClick = function()
        pending = nil
        openTab(tab.context)
      end,
    }))
  end
  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({ gap = 4, align = "center", justify = "center" }, items))
end

function update()
  if pending ~= nil then
    if noctalia.nowMs() - pendingSince >= dwellMs then
      local context = pending
      pending = nil
      openTab(context)
      noctalia.setUpdateInterval(idleIntervalMs)
    end
    return
  end
  noctalia.setUpdateInterval(idleIntervalMs)
  render()
end

-- `noctalia msg plugin fool/dashboard:tabs focused open <context>` for testing.
function onIpc(event, payload)
  if event == "open" then
    openTab(payload ~= nil and payload ~= "" and payload or "home")
  end
end
