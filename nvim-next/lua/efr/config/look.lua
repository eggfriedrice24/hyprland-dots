-- Statusline, winbar and tabline (efr/util/), their colours from the eggfriedrice palette's roles,
-- and :ThemeReload for the local theme build.

-- Efr* groups for the bars, from palette roles (never literals). The theme is transparent, so the
-- bars take the palette's own backgrounds, as the old lualine theme did.
local function highlights()
	local ok, theme = pcall(require, "eggfriedrice")
	if not ok then
		-- no theme checkout: the built-in groups
		for group, link in pairs({
			EfrSl = "StatusLine",
			EfrSlB = "StatusLine",
			EfrWinbar = "WinBar",
			EfrWinbarNC = "WinBarNC",
			EfrTab = "TabLine",
			EfrTabSel = "TabLineSel",
			EfrTabFill = "TabLineFill",
		}) do
			vim.api.nvim_set_hl(0, group, { link = link })
		end
		return
	end
	local c = require("eggfriedrice.colors").get(theme.config)
	local function block(color)
		return { fg = c.bg, bg = color, bold = true }
	end
	local groups = {
		EfrSlNormal = block(c.yellow),
		EfrSlInsert = block(c.green),
		EfrSlVisual = block(c.purple),
		EfrSlReplace = block(c.red),
		EfrSlCommand = block(c.cyan),
		EfrSlB = { fg = c.fg, bg = c.bg_light },
		EfrSlAdd = { fg = c.git_add, bg = c.bg_light },
		EfrSlChange = { fg = c.git_change, bg = c.bg_light },
		EfrSlDelete = { fg = c.git_delete, bg = c.bg_light },
		EfrSl = { fg = c.fg_dark, bg = c.bg_dark },
		EfrSlModified = { fg = c.git_change, bg = c.bg_dark },
		EfrSlError = { fg = c.error, bg = c.bg_dark },
		EfrSlWarn = { fg = c.warning, bg = c.bg_dark },
		EfrSlInfo = { fg = c.info, bg = c.bg_dark },
		EfrSlHint = { fg = c.hint, bg = c.bg_dark },
		EfrSlAccent = { fg = c.yellow, bg = c.bg_dark },
		EfrSlLsp = { fg = c.cyan, bg = c.bg_dark },
		-- the active window's name in the yolk, as incline had it
		EfrWinbar = block(c.yellow),
		EfrWinbarNC = { fg = c.fg_gutter_ui, bg = c.bg_dark },
		EfrTab = { fg = c.fg_gutter_ui, bg = c.bg_dark },
		EfrTabSel = block(c.yellow),
		EfrTabFill = { bg = c.bg_dark },
	}
	for group, spec in pairs(groups) do
		vim.api.nvim_set_hl(0, group, spec)
	end
end

local group = vim.api.nvim_create_augroup("efr.look", { clear = true })
highlights()
vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = highlights })

vim.o.statusline = "%!v:lua.require'efr.util.statusline'.render()"
-- pending keys (d3, "a) show in the statusline: the : box floats, so the bottom row is gone
vim.o.showcmdloc = "statusline"
vim.o.showtabline = 1
vim.o.tabline = "%!v:lua.require'efr.util.tabline'.render()"

-- what the statusline shows changes without a redraw of its own
vim.api.nvim_create_autocmd({ "RecordingEnter", "RecordingLeave", "DiagnosticChanged" }, {
	group = group,
	callback = function()
		vim.schedule(function()
			vim.cmd.redrawstatus()
		end)
	end,
})
vim.api.nvim_create_autocmd("User", {
	group = group,
	pattern = "GitSignsUpdate",
	callback = function()
		vim.cmd.redrawstatus()
	end,
})
vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach" }, {
	group = group,
	callback = function(ev)
		-- on detach the client is still listed until this event has run
		vim.schedule(function()
			if vim.api.nvim_buf_is_valid(ev.buf) then
				require("efr.util.statusline").track_lsp(ev.buf)
				vim.cmd.redrawstatus()
			end
		end)
	end,
})

vim.api.nvim_create_autocmd({ "BufWinEnter", "WinNew", "WinClosed", "TabEnter", "WinEnter" }, {
	group = group,
	callback = function()
		-- after the layout settles: a closing window is still listed during WinClosed
		vim.schedule(function()
			require("efr.util.winbar").update()
		end)
	end,
})

-- :ThemeReload: re-read the local eggfriedrice build. require() caches modules, so palette edits are
-- invisible until the eggfriedrice.* entries go; the setup options carry over, and :colorscheme
-- fires ColorScheme, which recolours the bars above
vim.api.nvim_create_user_command("ThemeReload", function()
	local ok, theme = pcall(require, "eggfriedrice")
	if not ok then
		return vim.notify("eggfriedrice is not loaded", vim.log.levels.WARN)
	end
	local config = theme.config
	for name in pairs(package.loaded) do
		if name == "eggfriedrice" or name:find("^eggfriedrice%.") then
			package.loaded[name] = nil
		end
	end
	require("eggfriedrice").setup(config)
	vim.cmd.colorscheme("eggfriedrice")
	vim.notify("eggfriedrice reloaded")
end, { desc = "Reload the local eggfriedrice build" })
