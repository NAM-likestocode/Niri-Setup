-- Dashboard button for the top strip.
--
-- Built-in bar widgets only react to clicks. This one opens the control
-- center (the dashboard card) as soon as the pointer enters it, and stays
-- clickable as a fallback. The panel keeps Noctalia's normal behaviour after
-- that: it stays open until you click elsewhere or press Escape.
--
-- Placement is decided by `[shell].panel_anchor_bar` in config.toml, which
-- makes the card hang from the top strip.

local function openDashboard()
  -- `panel-open` (not toggle) so repeated hovers never close the card.
  noctalia.runAsync({ "noctalia", "msg", "panel-open", "control-center" }, function(result)
    if result.exitCode ~= 0 then
      noctalia.log("panel-open failed: " .. tostring(result.stderr))
    end
  end)
end

function onHover(state)
  if state == "true" then
    openDashboard()
  end
end

function onClick()
  openDashboard()
end

-- `noctalia msg plugin fool/dashboard:button focused open` for testing.
function onIpc(event)
  if event == "open" then
    openDashboard()
  end
end

function update()
  -- Static content; tick rarely.
  noctalia.setUpdateInterval(60000)
  local container = barWidget.isVertical() and ui.column or ui.row
  barWidget.render(container({
    align = "center",
    justify = "center",
    paddingH = 6,
    onHover = "onHover",
    onClick = "onClick",
  }, {
    ui.glyph({ name = "layout-dashboard", size = 18 }),
  }))
end
