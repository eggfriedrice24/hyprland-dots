local pack = require("efr.pack")

-- Colour values painted in their own colour. Language servers already do it for CSS and Tailwind
-- (Neovim 0.12's LSP document colours); this covers hex, rgb and hsl literals everywhere else
-- (Lua, configs, the theme's own files) and CSS variables. Loads after the first file is drawn.
vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
	group = vim.api.nvim_create_augroup("efr.colors", { clear = true }),
	once = true,
	callback = function()
		vim.schedule(function()
			pack.ensure("nvim-highlight-colors")
		end)
	end,
})

return {
	{
		src = pack.gh("brenoprata10/nvim-highlight-colors"),
		lazy = true,
		setup = function()
			require("nvim-highlight-colors").setup({
				render = "background",
				enable_hex = true,
				enable_short_hex = true,
				enable_rgb = true,
				enable_hsl = true,
				enable_hsl_without_function = true,
				enable_ansi = true,
				enable_var_usage = true,
				-- tailwindcss's own document colours cover classes
				enable_tailwind = false,
			})
		end,
	},
}
