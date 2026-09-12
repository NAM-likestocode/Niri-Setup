--!nonstrict
-- [[panel]] entry: the drop-down for the bar widget and the control-center tile.
--
--   header       state glyph, reload button, close
--   status card  state, relay, location, exit IP; Connect/Disconnect + Reconnect
--   picker       search field over `mullvad relay list`; click a country to use
--                any relay there, expand it (chevron) and click a city for that
--                city. Picking sets the relay constraint and connects.
--
-- Data comes from the CLI: `mullvad relay list` (once per open, cached),
-- `mullvad relay get` (current constraint), and the service's "mullvad.status".

local mullvad = require("./mullvad.luau")

local status = noctalia.state.get(mullvad.STATUS_KEY) or mullvad.emptyStatus("unavailable", "waiting for service")
local countries = nil -- parsed relay list, nil until loaded
local loadError = ""
local loading = false
local constraint = {} -- { country=, city=, hostname= } codes from `relay get`
local filter = ""
local expanded = {} -- country code -> true
local hovered = nil -- row key under the pointer
local busy = false -- an action (connect/pick) is in flight
local openSeq = 0 -- bumps the search input key so it resets and refocuses per open

local render -- forward declaration

local function requestRefresh()
  noctalia.state.set("mullvad.refresh", noctalia.nowMs())
end

-- ── data loading ────────────────────────────────────────────────────────────

local function loadConstraint(then_)
  mullvad.run({ "relay", "get" }, function(ok, stdout)
    if ok then
      constraint = mullvad.parseLocationConstraint(stdout)
      if constraint.country then
        expanded[constraint.country] = true
      end
    end
    if then_ then
      then_()
    else
      render()
    end
  end)
end

local function loadRelays(force)
  if loading or (countries and not force) then
    return
  end
  loading = true
  loadError = ""
  render()
  mullvad.run({ "relay", "list" }, function(ok, stdout, stderr)
    loading = false
    if ok then
      countries = mullvad.parseRelayList(stdout)
      if #countries == 0 then
        loadError = "No relays in `mullvad relay list` output."
      end
    else
      countries = countries or {}
      loadError = stderr ~= "" and stderr or "mullvad relay list failed"
    end
    render()
  end)
end

-- ── actions ─────────────────────────────────────────────────────────────────

local function finishAction()
  busy = false
  requestRefresh()
  loadConstraint()
end

local function pick(countryCode, cityCode)
  if busy then
    return
  end
  busy = true
  render()
  local args = { "relay", "set", "location", countryCode }
  if cityCode then
    table.insert(args, cityCode)
  end
  mullvad.run(args, function(ok, _stdout, stderr)
    if not ok then
      noctalia.notifyError("Mullvad: could not set location", stderr)
      finishAction()
      return
    end
    -- The daemon reconnects by itself when the constraint changes while
    -- connected; `connect` covers the disconnected case and is a no-op otherwise.
    mullvad.run({ "connect" }, function(connected, _out, err)
      if not connected then
        noctalia.notifyError("Mullvad: connect failed", err)
      end
      finishAction()
    end)
  end)
end

function onToggleClicked()
  if busy then
    return
  end
  busy = true
  render()
  local args = mullvad.isUp(status.state) and { "disconnect" } or { "connect" }
  mullvad.run(args, function(ok, _stdout, stderr)
    if not ok then
      noctalia.notifyError("Mullvad: " .. args[1] .. " failed", stderr)
    end
    finishAction()
  end)
end

function onReconnectClicked()
  if busy then
    return
  end
  busy = true
  render()
  mullvad.run({ "reconnect" }, function(ok, _stdout, stderr)
    if not ok then
      noctalia.notifyError("Mullvad: reconnect failed", stderr)
    end
    finishAction()
  end)
end

function onReloadClicked()
  requestRefresh()
  loadConstraint(function()
    loadRelays(true)
  end)
end

function onCloseClicked()
  panel.close()
end

function onFilterChanged(value)
  filter = string.lower(noctalia.string.trim(value or ""))
  render()
end

function onRowHover(state, key)
  if state == "true" then
    hovered = key
  elseif hovered == key then
    hovered = nil
  end
  render()
end

-- ── rendering ───────────────────────────────────────────────────────────────

local function matches(text)
  return filter == "" or string.find(string.lower(text), filter, 1, true) ~= nil
end

local function rowFill(key, selected)
  if selected then
    return "primary/0.18"
  elseif hovered == key then
    return "on_surface/0.08"
  end
  return nil
end

local function countryRow(country, showCities)
  local key = "c:" .. country.code
  local selected = constraint.country == country.code and constraint.city == nil
  local chevron = showCities and "chevron-down" or "chevron-right"
  local code = country.code
  return ui.row({
    key = key,
    align = "center",
    gap = 6,
    paddingH = 6,
    paddingV = 2,
    radius = 8,
    fill = rowFill(key, selected),
    onHover = "onRowHover",
    onClick = function()
      pick(code, nil)
    end,
  }, {
    ui.button({
      key = key .. ":x",
      glyph = chevron,
      glyphSize = 14,
      variant = "ghost",
      controlSize = "sm",
      width = 28,
      tooltip = showCities and "Hide cities" or "Show cities",
      onClick = function()
        expanded[code] = not expanded[code]
        render()
      end,
    }),
    ui.label({ text = country.name, flexGrow = 1, fontWeight = selected and "bold" or "normal" }),
    ui.label({ text = string.upper(country.code), color = "on_surface_variant", fontSize = 12 }),
    ui.glyph({ name = "check", size = 14, color = "primary", visible = selected }),
  })
end

local function cityRow(country, city)
  local key = "y:" .. country.code .. ":" .. city.code
  local selected = constraint.country == country.code and constraint.city == city.code
  local countryCode, cityCode = country.code, city.code
  return ui.row({
    key = key,
    align = "center",
    gap = 6,
    paddingH = 6,
    paddingV = 5,
    radius = 8,
    fill = rowFill(key, selected),
    onHover = "onRowHover",
    onClick = function()
      pick(countryCode, cityCode)
    end,
  }, {
    -- Indent under the country's chevron; a box keeps a fixed width (a spacer grows).
    ui.box({ width = 28, height = 4, fill = "on_surface/0" }),
    ui.label({ text = city.name, flexGrow = 1, fontWeight = selected and "bold" or "normal" }),
    ui.label({
      text = city.relays == 1 and "1 relay" or (city.relays .. " relays"),
      color = "on_surface_variant",
      fontSize = 12,
    }),
    ui.glyph({ name = "check", size = 14, color = "primary", visible = selected }),
  })
end

local function listRows()
  if countries == nil then
    return { ui.label({ text = loading and "Loading relay list…" or "", color = "on_surface_variant" }) }
  end
  local rows = {}
  local filtering = filter ~= ""
  for _, country in ipairs(countries) do
    local countryHit = matches(country.name) or matches(country.code)
    local cities = {}
    if filtering and not countryHit then
      for _, city in ipairs(country.cities) do
        if matches(city.name) or matches(city.code) then
          table.insert(cities, city)
        end
      end
    else
      cities = country.cities
    end
    local show = (not filtering) or countryHit or #cities > 0
    if show then
      local showCities = filtering or expanded[country.code] == true
      table.insert(rows, countryRow(country, showCities))
      if showCities then
        for _, city in ipairs(cities) do
          table.insert(rows, cityRow(country, city))
        end
      end
    end
  end
  if #rows == 0 then
    table.insert(rows, ui.label({ text = "No match.", color = "on_surface_variant" }))
  end
  return rows
end

local function statusCard()
  local state = status.state
  local color = mullvad.COLOR[state] or "on_surface_variant"
  local up = mullvad.isUp(state)
  local usable = state ~= "unavailable"

  local detail = ""
  if status.hostname ~= "" then
    detail = status.hostname
  end
  local place = mullvad.place(status)
  if place ~= "" then
    detail = detail ~= "" and (detail .. " · " .. place) or place
  end
  if detail == "" then
    detail = status.message ~= "" and status.message or "—"
  end

  local extras = {}
  if status.ipv4 ~= "" then
    table.insert(extras, status.ipv4)
  end
  for _, feature in ipairs(status.features or {}) do
    if feature == "QuantumResistance" then
      table.insert(extras, "quantum-resistant")
    elseif feature == "Daita" then
      table.insert(extras, "DAITA")
    elseif feature == "Multihop" then
      table.insert(extras, "multihop")
    elseif feature == "LockdownMode" then
      table.insert(extras, "lockdown")
    end
  end
  if state == "error" and status.message ~= "" and detail ~= status.message then
    table.insert(extras, status.message)
  end

  return ui.column({ gap = 6, padding = 12, radius = 12, fill = "surface_variant/0.55" }, {
    ui.row({ align = "center", gap = 10 }, {
      ui.box({ width = 10, height = 10, radius = 5, fill = color }),
      ui.label({ text = mullvad.LABEL[state] or state, fontWeight = "bold", fontSize = 15, flexGrow = 1 }),
      ui.button({
        glyph = "refresh",
        variant = "ghost",
        controlSize = "sm",
        tooltip = "Reconnect",
        enabled = usable and state == "connected" and not busy,
        onClick = "onReconnectClicked",
      }),
      ui.button({
        text = up and "Disconnect" or "Connect",
        variant = up and "outline" or "primary",
        controlSize = "sm",
        enabled = usable and not busy,
        onClick = "onToggleClicked",
      }),
    }),
    ui.label({ text = detail, color = "on_surface_variant", maxLines = 1 }),
    ui.label({ text = table.concat(extras, " · "), color = "on_surface_variant", fontSize = 12, visible = #extras > 0 }),
  })
end

render = function()
  local children = {
    ui.row({ align = "center", gap = 8 }, {
      ui.glyph({ name = mullvad.GLYPH[status.state] or "shield", size = 18, color = mullvad.COLOR[status.state] }),
      ui.label({ text = "Mullvad VPN", fontSize = 16, fontWeight = "bold", flexGrow = 1 }),
      ui.button({ glyph = "reload", variant = "ghost", controlSize = "sm", tooltip = "Reload relay list", enabled = not loading, onClick = "onReloadClicked" }),
      ui.button({ glyph = "x", variant = "ghost", controlSize = "sm", onClick = "onCloseClicked" }),
    }),
    statusCard(),
    ui.input({
      key = "filter-" .. openSeq,
      placeholder = "Search country or city…",
      controlSize = "sm",
      focus = true,
      onChange = "onFilterChanged",
    }),
  }
  if loadError ~= "" then
    table.insert(children, ui.label({ text = loadError, color = "error", maxLines = 2 }))
  end
  table.insert(children, ui.scroll({ flexGrow = 1, gap = 2 }, listRows()))
  panel.render(ui.column({ flexGrow = 1, gap = 10 }, children))
end

noctalia.state.watch(mullvad.STATUS_KEY, function(value)
  if type(value) == "table" then
    status = value
  else
    status = mullvad.emptyStatus("unavailable", "service stopped")
  end
  render()
end)

function onOpen(_context)
  openSeq += 1
  filter = ""
  hovered = nil
  render()
  requestRefresh()
  loadConstraint(function()
    render()
    loadRelays(false)
  end)
end

function onClose()
  hovered = nil
end
