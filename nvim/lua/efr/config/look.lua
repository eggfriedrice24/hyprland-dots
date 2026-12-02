-- Statusline, winbar and tabline (efr/util/), their colours from the eggfriedrice palette's roles,
-- and :ThemeReload for the local theme build.

-- Efr* groups for the bars, from palette roles (never literals). One bg_dark strip with one
-- filled chip, the mode, as the tmux session and the waybar workspace have it; line:col closes the
-- right end on a raised bg_light block. The winbar has no background: the code under it stays glass.
local function highlights()
	local ok, theme = pcall(require, "eggfriedrice")
	if not ok then
		-- no theme checkout: the built-in groups
		for group, link in pairs({
			EfrSl = "StatusLine",
			EfrSlPos = "StatusLine",
			EfrWinName = "WinBar",
			EfrWinNC = "WinBarNC",
			EfrTab = "TabLine",
			EfrTabSel = "TabLineSel",
			EfrTabFill = "TabLineFill",
			EfrKeysKey = "Special",
			EfrKeysDesc = "NormalFloat",
			EfrKeysHead = "Title",
			EfrKeysMode = "Comment",
		}) do
			vim.api.nvim_set_hl(0, group, { link = link })
		end
		return
	end
	local c = require("eggfriedrice.colors").get(theme.config)
	local strip, raised = c.bg_dark, c.bg_light
	local function chip(color)
		return { fg = c.bg_dark, bg = color, bold = true }
	end
	local tab = { bg = raised }
	local groups = {
		EfrSlNormal = chip(c.yellow),
		EfrSlInsert = chip(c.green),
		EfrSlVisual = chip(c.purple),
		EfrSlReplace = chip(c.red),
		EfrSlCommand = chip(c.orange),
		EfrSlTerminal = chip(c.cyan),
		EfrSl = { fg = c.fg_dark, bg = strip },
		EfrSlBranchIcon = { fg = c.purple, bg = strip },
		EfrSlAdd = { fg = c.git_add, bg = strip },
		EfrSlChange = { fg = c.git_change, bg = strip },
		EfrSlDelete = { fg = c.git_delete, bg = strip },
		EfrSlDir = { fg = c.comment, bg = strip },
		EfrSlFile = { fg = c.fg, bg = strip, bold = true },
		EfrSlModified = { fg = c.yellow, bg = strip },
		EfrSlError = { fg = c.error, bg = strip },
		EfrSlWarn = { fg = c.warning, bg = strip },
		EfrSlInfo = { fg = c.info, bg = strip },
		EfrSlHint = { fg = c.hint, bg = strip },
		EfrSlDim = { fg = c.comment, bg = strip },
		EfrSlRec = { fg = c.red, bg = strip, bold = true },
		EfrSlBase = { fg = c.git_change, bg = strip },
		EfrSlPos = { fg = c.fg, bg = raised, bold = true },
		EfrSlPct = { fg = c.comment, bg = raised },
		-- tabs: the current one raised, its number in the yolk (a terminal underline would run
		-- through the letters, not under them)
		EfrTabFill = { bg = strip },
		EfrTab = { fg = c.comment, bg = strip },
		EfrTabNum = { fg = c.fg_gutter_ui, bg = strip },
		EfrTabModified = { fg = c.yellow, bg = strip },
		EfrTabSel = vim.tbl_extend("force", tab, { fg = c.fg, bold = true }),
		EfrTabNumSel = vim.tbl_extend("force", tab, { fg = c.yellow, bold = true }),
		EfrTabModifiedSel = vim.tbl_extend("force", tab, { fg = c.yellow }),
		-- splits: a yolk ▎ before the active label, like lazygit's focused border
		EfrWinMark = { fg = c.yellow },
		EfrWinDir = { fg = c.comment },
		EfrWinName = { fg = c.fg, bold = true },
		EfrWinModified = { fg = c.yellow },
		EfrWinNC = { fg = c.comment },
		-- the cheatsheet (<leader>?): keys in the yolk, sections plain bold, modes dim
		EfrKeysKey = { fg = c.yellow },
		EfrKeysDesc = { fg = c.fg },
		EfrKeysHead = { fg = c.fg, bold = true },
		EfrKeysMode = { fg = c.fg_gutter_ui },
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
