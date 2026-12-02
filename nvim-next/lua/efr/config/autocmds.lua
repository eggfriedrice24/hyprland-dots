local group = vim.api.nvim_create_augroup("efr", { clear = true })
local autocmd = vim.api.nvim_create_autocmd

-- prose wraps at the window edge
autocmd("FileType", {
	group = group,
	pattern = { "markdown", "mdx" },
	callback = function()
		vim.opt_local.wrap = true
		vim.opt_local.linebreak = true
	end,
})

-- flash what was just yanked
autocmd("TextYankPost", {
	group = group,
	callback = function()
		vim.hl.on_yank({ timeout = 150 })
	end,
})

-- the cursorline marks the focused window only
autocmd({ "WinEnter", "BufWinEnter" }, {
	group = group,
	callback = function()
		vim.wo.cursorline = true
	end,
})
autocmd("WinLeave", {
	group = group,
	callback = function()
		vim.wo.cursorline = false
	end,
})
