-- The start screen of a bare `nvim`, snacks.nvim's dashboard: the eggfriedrice egg, a few keys
-- and the startup time. The egg is the real image, drawn through the kitty graphics protocol
-- (Ghostty has it); where the terminal has none (SSH from another terminal, the console) the
-- dashboard goes without it. efr/plugins/picker.lua loads snacks on UIEnter for a bare start only.
local M = {}

local svg = vim.fn.stdpath("config") .. "/assets/egg.svg"
local png = vim.fn.stdpath("cache") .. "/efr/egg.png"

-- the most rows and columns the egg takes; snacks fits it inside them, keeping its shape
local ROWS, COLS = 10, 30

--- The egg as a PNG: rendered from the SVG on first use, and again after the SVG changes.
---@return string?
local function egg()
	local src, out = vim.uv.fs_stat(svg), vim.uv.fs_stat(png)
	if not src then
		return nil
	end
	if out and out.mtime.sec >= src.mtime.sec then
		return png
	end
	if vim.fn.executable("rsvg-convert") == 0 then
		return nil
	end
	vim.fn.mkdir(vim.fs.dirname(png), "p")
	-- wider than COLS cells ever are, so snacks only ever scales it down
	local done = vim.system({ "rsvg-convert", "-w", "600", "-o", png, svg }):wait()
	return done.code == 0 and png or nil
end

--- Run `cb` once the terminal has answered a device attributes query (ESC[c), or after a second
--- when it never does.
---@param cb fun()
local function after_answers(cb)
	local done = false
	local function run()
		if not done then
			done = true
			vim.schedule(cb)
		end
	end
	vim.api.nvim_create_autocmd("TermResponse", {
		group = vim.api.nvim_create_augroup("efr.dashboard.answer", { clear = true }),
		callback = function(ev)
			if (ev.data and ev.data.sequence or ""):match("%[%?[%d;]*c$") then
				run()
				return true -- deletes this handler
			end
		end,
	})
	vim.api.nvim_ui_send("\27[c")
	vim.defer_fn(run, 1000)
end

--- Blank rows with the egg laid over them, centred in the dashboard's width. The size is fitted
--- before the rows are counted, so the keys below sit right under the egg.
---@param self snacks.dashboard.Class
local function egg_section(self)
	-- snacks asks the terminal what it is and waits up to 1.5 s for the answer, which the console
	-- never sends: ask only a terminal whose TERM says it draws images
	local term = vim.env.TERM or ""
	if not (term:find("ghostty") or term:find("kitty") or term:find("wezterm")) then
		return nil
	end
	local file = Snacks.image.supports_terminal() and egg()
	if not file then
		return nil
	end
	local size = Snacks.image.util.fit(file, { width = COLS, height = ROWS })
	return {
		text = ("\n"):rep(size.height - 1),
		padding = 2,
		render = function(_, pos)
			-- pos is the row (1-based) and the column just before the item
			local col = pos[2] + 1 + math.floor((self.opts.width - size.width) / 2)
			-- A full clear of the screen (ESC[2J) deletes the terminal's images, and startup owes a
			-- few, drawn as the terminal's answers come in. So the egg waits for the answer to a
			-- query of its own (answers come in order, so every earlier one is in), then for a
			-- :redraw that draws any clear still owed...
			after_answers(function()
				if not vim.api.nvim_buf_is_valid(self.buf) then
					return
				end
				vim.cmd.redraw()
				-- ...and is sent again on every draw (only its path goes over): snacks believes an
				-- image it once sent is still there
				Snacks.image.image.new(file).sent = false
				local old = self.efr_egg
				self.efr_egg = Snacks.image.placement.new(self.buf, file, {
					pos = { pos[1], col },
					-- laid over these rows (conceal), not pushed below them in virtual lines
					range = { pos[1], col, pos[1] + size.height - 1, col },
					width = size.width,
					height = size.height,
					inline = true,
					conceal = true,
				})
				-- the old egg (a redraw: a resize) closes after the new one is placed, as closing an
				-- image's last placement deletes the image in the terminal
				if old then
					old:close()
				else
					vim.api.nvim_create_autocmd("User", {
						group = self.augroup,
						pattern = "SnacksDashboardClosed",
						once = true,
						callback = function()
							self.efr_egg:close()
						end,
					})
				end
			end)
		end,
	}
end

local ms ---@type string?

--- From the first line of init.lua to the dashboard, so Neovim's own few milliseconds before the
--- config are left out; measured once, on the first draw.
local function footer()
	ms = ms or ("%.1f"):format((vim.uv.hrtime() - (vim.g.efr_start or vim.uv.hrtime())) / 1e6)
	return { align = "center", text = { { "ready in " .. ms .. " ms", hl = "footer" } } }
end

--- The dashboard part of snacks' setup.
---@return snacks.dashboard.Config
function M.opts()
	-- a resize passes through smaller sizes, which scroll the dashboard to keep the cursor in
	-- view, and nothing scrolls it back: once it fits again, it starts at its first line
	vim.api.nvim_create_autocmd("User", {
		group = vim.api.nvim_create_augroup("efr.dashboard", { clear = true }),
		pattern = "SnacksDashboardUpdatePost",
		callback = function()
			for _, win in ipairs(vim.api.nvim_list_wins()) do
				local buf = vim.api.nvim_win_get_buf(win)
				if
					vim.bo[buf].filetype == "snacks_dashboard"
					and vim.api.nvim_buf_line_count(buf) <= vim.api.nvim_win_get_height(win)
				then
					vim.api.nvim_win_call(win, function()
						vim.fn.winrestview({ topline = 1 })
					end)
				end
			end
		end,
	})
	return {
		width = 44,
		preset = {
			-- stylua: ignore
			keys = {
				{ icon = "\u{f002} ", key = "f", desc = "Find file", action = function() Snacks.picker.files() end },
				{ icon = "\u{f0c5} ", key = "r", desc = "Recent files", action = function() Snacks.picker.recent() end },
				{ icon = "\u{f022} ", key = "g", desc = "Grep", action = function() Snacks.picker.grep() end },
				{ icon = "\u{f15b} ", key = "n", desc = "New file", action = ":ene | startinsert" },
				{ icon = "\u{f423} ", key = "c", desc = "Config", action = function() Snacks.picker.files({ cwd = vim.fn.stdpath("config") }) end },
				{ icon = "\u{f426} ", key = "q", desc = "Quit", action = ":qa" },
			},
		},
		sections = {
			egg_section,
			{ section = "keys", gap = 1, padding = 2 },
			footer,
		},
	}
end

return M
