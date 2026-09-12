--!nonstrict
-- Headless [[service]] entry: the single source of truth for the tunnel state.
--
-- `mullvad status listen` prints a state line ("Connected", "Connecting...",
-- "Disconnected", ...) every time the daemon changes state, followed by indented
-- detail lines. Rather than parse that text, every state line triggers one
-- `mullvad status -j` call and the JSON result is published as "mullvad.status"
-- for the bar widget, panel, and control-center tile.
--
-- runStream never reports its child exiting (daemon restart, CLI upgrade), so a
-- slow poll backs it up: it keeps the state fresh and re-arms the stream when
-- `mullvad status listen` is no longer running.

local mullvad = require("./mullvad.luau")

local POLL_MS = 15000

local available = mullvad.available()
local streaming = false
local refreshing = false
local refreshAgain = false

local function publish(status)
  noctalia.state.set(mullvad.STATUS_KEY, status)
end

local function refresh()
  if not available then
    publish(mullvad.emptyStatus("unavailable", "mullvad CLI not installed"))
    return
  end
  if refreshing then
    -- Coalesce bursts (connecting -> connected arrives within milliseconds).
    refreshAgain = true
    return
  end
  refreshing = true
  mullvad.run({ "status", "-j" }, function(ok, stdout, stderr)
    refreshing = false
    if ok then
      publish(mullvad.parseStatus(stdout))
    else
      publish(mullvad.emptyStatus("unavailable", stderr ~= "" and stderr or "mullvad-daemon not reachable"))
    end
    if refreshAgain then
      refreshAgain = false
      refresh()
    end
  end)
end

local function onStreamLine(line)
  -- Detail lines are indented; only the state line matters.
  if line ~= "" and string.match(line, "^%S") then
    refresh()
  end
end

local function startStream()
  if not available or streaming then
    return
  end
  streaming = noctalia.runStream("mullvad status listen", onStreamLine)
  if not streaming then
    noctalia.log("mullvad: could not start `mullvad status listen`; polling only")
  end
end

local function verifyStream()
  if not available then
    return
  end
  local asked = noctalia.processMatches(function(matched)
    if not matched then
      streaming = false
      startStream()
    end
  end, "mullvad", "status", "listen")
  if not asked then
    streaming = false
    startStream()
  end
end

noctalia.setUpdateInterval(POLL_MS)

function update()
  refresh()
  verifyStream()
end

-- A UI entry can ask for an immediate refresh (after an action) by bumping this key.
noctalia.state.watch("mullvad.refresh", function()
  refresh()
end)

function onExit()
  publish(nil)
end

refresh()
startStream()
