-- Little Zen (Zen 1.25b): the small Zen window, opened from any app and always floating at a fixed size
-- in the middle of the monitor. Zen's Linux build has no global shortcut, so open() hands its own Alt+L
-- to the main window, starting Zen first when it is not running (Little Zen is a window of the running
-- browser). keybinds.lua binds open() to SUPER+SHIFT+T

local M = {}

local W, H = 1100, 800

local function is_little(w)
	return w.class == "zen"
		and (w.initial_title == "Little Zen" or (w.title or ""):find("Little Zen$") ~= nil)
end

local function find(little)
	for _, w in ipairs(hl.get_windows()) do
		if w.mapped and w.class == "zen" and is_little(w) == little then
			return w
		end
	end
end

-- float, size and centre one by address: dispatch runs later, when the event's window object may
-- have expired. It opens as a search bar titled just "Little Zen", whose size Zen pins (and centres
-- itself), so only a window showing a page gets the fixed size
local function place(w)
	local sel = "address:" .. w.address
	if (w.fullscreen or 0) ~= 0 then
		hl.dispatch(hl.dsp.window.fullscreen({ mode = "maximized", action = "unset", window = sel }))
	end
	if not w.floating then
		hl.dispatch(hl.dsp.window.float({ action = "set", window = sel }))
	end
	local size = w.size or {}
	if w.title ~= "Little Zen" and (size.x ~= W or size.y ~= H) then
		hl.dispatch(hl.dsp.window.resize({ x = W, y = H, window = sel }))
		hl.dispatch(hl.dsp.window.center({ window = sel }))
	end
end

-- Zen asks to maximize Little Zen, which fills the monitor like a tiled window; tiled, the main
-- window gains nothing from it either
hl.window_rule({ match = { class = "^(zen)$" }, suppress_event = "maximize" })

-- Alt+L maps it as "Little Zen", which this rule catches before it shows
hl.window_rule({
	match = { class = "^(zen)$", initial_title = "^(Little Zen)$" },
	float = true,
	center = true,
})

-- one opened for a link (from another app, Ctrl+Alt+click) maps under the page title and is renamed
-- "... - Little Zen" later, too late for the rule; and the bar grows into a page at whatever size
-- Zen last saw, so the size is put back on every title change
hl.on("window.title", function(w)
	if w ~= nil and is_little(w) then
		place(w)
	end
end)

local timer

function M.open()
	local ws = hl.get_active_workspace()
	if ws == nil or ws.id == nil then
		return
	end

	-- one at a time (Alt+L does nothing while one is open): bring that one here
	local open = find(true)
	if open ~= nil then
		local sel = "address:" .. open.address
		hl.dispatch(hl.dsp.window.move({ workspace = ws.id, window = sel }))
		hl.dispatch(hl.dsp.focus({ window = sel }))
		return
	end

	-- sending the key focuses the main window for a moment, so Little Zen would map on its workspace,
	-- and moving it once mapped makes Zen close an empty one: this rule puts it here before it maps
	hl.window_rule({
		name = "little-zen-workspace",
		match = { class = "^(zen)$", initial_title = "^(Little Zen)$" },
		workspace = tostring(ws.id),
	})

	local function send()
		local main = find(false)
		if main ~= nil then
			hl.dispatch(
				hl.dsp.send_shortcut({ mods = "ALT", key = "L", window = "address:" .. main.address })
			)
		end
		return main
	end

	-- at once when Zen runs; then again until it opens, as Zen drops one now and then, and a browser
	-- just started maps its window before it listens for keys
	if send() == nil then
		hl.exec_cmd("zen-browser")
	end
	if timer ~= nil then
		timer:set_enabled(false)
	end
	local ticks = 0
	timer = hl.timer(function()
		ticks = ticks + 1
		local little = find(true)
		if little ~= nil then
			place(little)
			timer:set_enabled(false)
			return
		end
		send()
		if ticks >= 30 then
			timer:set_enabled(false)
		end
	end, { timeout = 400, type = "repeat" })
end

return M
