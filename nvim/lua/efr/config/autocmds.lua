local group = vim.api.nvim_create_augroup("efr", { clear = true })
local autocmd = vim.api.nvim_create_autocmd

-- prose wraps at the window edge, when it is not wrapped already: a file whose only long lines are
-- table rows (a formatter pads each row to the widest cell) stays unwrapped, or every row would fold
autocmd("FileType", {
	group = group,
	pattern = { "markdown", "mdx" },
	callback = function(ev)
		for _, line in ipairs(vim.api.nvim_buf_get_lines(ev.buf, 0, 5000, false)) do
			if #line > 120 and not line:find("^%s*|") and vim.api.nvim_strwidth(line) > 120 then
				vim.opt_local.wrap = true
				vim.opt_local.linebreak = true
				return
			end
		end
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

-- files changed outside Neovim (Claude, a checkout) reload on their own: once a second, and when
-- the window or a buffer is entered; a buffer with unsaved edits still asks first
local function checktime()
	if vim.fn.mode() ~= "c" and vim.fn.getcmdwintype() == "" then
		vim.cmd("silent! checktime")
	end
end
vim.uv.new_timer():start(1000, 1000, vim.schedule_wrap(checktime))
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter" }, {
	group = vim.api.nvim_create_augroup("efr.checktime", { clear = true }),
	callback = checktime,
})
