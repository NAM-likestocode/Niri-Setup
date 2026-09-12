--!nonstrict
-- Shared helpers for the Mullvad plugin entries (require("./mullvad.luau")).
--
-- Everything talks to the `mullvad` CLI; the daemon (mullvad-daemon) owns the
-- tunnel, so no Electron GUI is needed. `status -j` gives one JSON document,
-- which the service turns into the flat table published as "mullvad.status":
--
--   state    "connected" | "connecting" | "disconnected" | "disconnecting"
--            | "error" | "unavailable"
--   hostname relay name (e.g. "ch-zrh-wg-403"), "" when unknown
--   country  / city  human names, "" when unknown
--   ipv4     visible exit address, "" when unknown
--   features table of feature indicator strings (e.g. "QuantumResistance")
--   message  free text for the error/unavailable states
--
-- The status table is published by the service only; the UI entries read it.

local M = {}

M.STATUS_KEY = "mullvad.status"
M.COMMAND_TIMEOUT_MS = 20000

M.GLYPH = {
  connected = "shield-check",
  connecting = "shield-half",
  disconnecting = "shield-half",
  disconnected = "shield-off",
  error = "shield-x",
  unavailable = "shield-off",
}

M.COLOR = {
  connected = "primary",
  connecting = "tertiary",
  disconnecting = "tertiary",
  disconnected = "error",
  error = "error",
  unavailable = "on_surface_variant",
}

M.LABEL = {
  connected = "Connected",
  connecting = "Connecting…",
  disconnecting = "Disconnecting…",
  disconnected = "Not connected",
  error = "Blocked",
  unavailable = "Unavailable",
}

function M.emptyStatus(state, message)
  return {
    state = state or "unavailable",
    hostname = "",
    country = "",
    city = "",
    ipv4 = "",
    features = {},
    message = message or "",
  }
end

function M.available()
  return noctalia.commandExists("mullvad")
end

-- Runs `mullvad <args...>`; onDone(ok, stdout, stderr) once it finishes.
function M.run(args, onDone)
  local argv = { "mullvad" }
  for _, arg in ipairs(args) do
    table.insert(argv, arg)
  end
  local started = noctalia.runAsync(argv, function(result)
    local ok = result.exitCode == 0 and not result.timedOut
    if onDone then
      onDone(ok, result.stdout or "", noctalia.string.trim(result.stderr or ""))
    end
  end, M.COMMAND_TIMEOUT_MS)
  if not started and onDone then
    onDone(false, "", "could not start mullvad")
  end
  return started
end

-- Fire-and-forget action with an error toast on failure.
function M.action(args, description)
  M.run(args, function(ok, _stdout, stderr)
    if not ok then
      noctalia.notifyError("Mullvad: " .. description .. " failed", stderr)
    end
  end)
end

function M.isUp(state)
  return state == "connected" or state == "connecting"
end

-- Connect when down, disconnect when up (or still connecting).
function M.toggle(status)
  if status and M.isUp(status.state) then
    M.action({ "disconnect" }, "disconnect")
  else
    M.action({ "connect" }, "connect")
  end
end

-- "Zurich, Switzerland" / "Switzerland" / "".
function M.place(status)
  if status.city ~= "" and status.country ~= "" then
    return status.city .. ", " .. status.country
  end
  return status.country ~= "" and status.country or status.city
end

-- Parses `mullvad status -j` into the flat status table.
function M.parseStatus(json)
  local decoded, err = noctalia.json.decode(json)
  if type(decoded) ~= "table" or type(decoded.state) ~= "string" then
    return M.emptyStatus("unavailable", err or "unexpected status output")
  end
  local status = M.emptyStatus(decoded.state)
  local details = decoded.details
  if type(details) == "table" then
    local location = details.location
    if type(location) == "table" then
      status.hostname = type(location.hostname) == "string" and location.hostname or ""
      status.country = type(location.country) == "string" and location.country or ""
      status.city = type(location.city) == "string" and location.city or ""
      status.ipv4 = type(location.ipv4) == "string" and location.ipv4 or ""
    end
    if type(details.feature_indicators) == "table" then
      status.features = details.feature_indicators
    end
    if decoded.state == "error" then
      local cause = details.cause
      if type(cause) == "table" then
        local reason = cause.reason or cause.kind or next(cause)
        status.message = tostring(reason)
      elseif cause ~= nil then
        status.message = tostring(cause)
      end
    end
  end
  return status
end

-- Parses `mullvad relay list` into an ordered array of
-- { code, name, cities = { { code, name, relays } } }.
function M.parseRelayList(text)
  local countries = {}
  local current = nil
  local currentCity = nil
  for line in string.gmatch(text, "[^\n]+") do
    if string.sub(line, 1, 2) == "\t\t" then
      if currentCity then
        currentCity.relays += 1
      end
    elseif string.sub(line, 1, 1) == "\t" then
      local name, code = string.match(line, "^\t(.-)%s+%((%w+)%)")
      if name and current then
        currentCity = { code = code, name = name, relays = 0 }
        table.insert(current.cities, currentCity)
      end
    else
      local name, code = string.match(line, "^(.-)%s+%((%a%a)%)%s*$")
      if name then
        current = { code = code, name = name, cities = {} }
        currentCity = nil
        table.insert(countries, current)
      end
    end
  end
  return countries
end

-- Parses the location line of `mullvad relay get` into { country, city } codes
-- (either may be nil; "any" gives an empty table).
function M.parseLocationConstraint(text)
  local value = string.match(text, "Location:%s*([^\n]+)")
  if not value then
    return {}
  end
  local tokens = {}
  for token in string.gmatch(noctalia.string.trim(value), "%S+") do
    table.insert(tokens, token)
  end
  local kind = tokens[1]
  if kind == "country" then
    return { country = tokens[2] }
  elseif kind == "city" then
    return { country = tokens[2], city = tokens[3] }
  elseif kind == "hostname" then
    -- Hostnames are "<country>-<city>-<type>-<n>"; the last token is the host.
    local host = tokens[#tokens] or ""
    local country, city = string.match(host, "^(%a%a)%-(%w+)%-")
    return { country = country, city = city, hostname = host }
  end
  return {}
end

return M
