-- eggfriedrice from the local checkout (stage 2 clones it on every machine). Kept off vim.pack on
-- purpose: a GitHub fallback would add a lockfile entry on whichever machine happened to use it.
local dir = vim.fn.expand("~/p/eggfriedrice.nvim")

if not vim.uv.fs_stat(dir) then
	vim.schedule(function()
		vim.notify("eggfriedrice.nvim not found at " .. dir .. ", using the default colorscheme", vim.log.levels.WARN)
	end)
	return
end

vim.opt.rtp:prepend(dir)
require("eggfriedrice").setup({ transparent = true })
vim.cmd.colorscheme("eggfriedrice")
