local pack = require("efr.pack")

--- A key that opens a snacks picker source, loading snacks on first use.
local function pick(lhs, source, opts, desc)
	pack.key("n", lhs, "snacks.nvim", function()
		Snacks.picker[source](opts)
	end, { desc = desc })
end

pick("ff", "files", nil, "Find files")
pick("ft", "grep", nil, "Grep")
pick("\\\\", "buffers", nil, "Buffers")
pick(";;", "resume", nil, "Resume the last picker")
pick(";e", "diagnostics", nil, "Diagnostics")
pick(";s", "treesitter", nil, "Symbols (treesitter)")
pick(";h", "git_diff", nil, "Changed hunks")
pick(";g", "git_status", nil, "Changed files")
pick("ht", "help", nil, "Help tags")
pick("fP", "files", { cwd = vim.fn.stdpath("data") .. "/site/pack/core/opt" }, "Find plugin file")

-- vim.ui.select (code actions, :Pick-style prompts) through the picker, without loading it early
---@diagnostic disable-next-line: duplicate-set-field
vim.ui.select = function(...)
	pack.ensure("snacks.nvim")
	return Snacks.picker.select(...)
end

return {
	{
		src = pack.gh("nvim-mini/mini.icons"),
		lazy = true,
		setup = function()
			require("mini.icons").setup()
			-- plugins that only know nvim-web-devicons get mini.icons instead
			MiniIcons.mock_nvim_web_devicons()
		end,
	},
	{
		src = pack.gh("folke/snacks.nvim"),
		lazy = true,
		deps = { "mini.icons" },
		setup = function()
			require("snacks").setup({
				picker = {
					enabled = true,
					-- telescope's dropdown: a search line over the results in one centred box,
					-- no preview (<a-p> shows it under the list when wanted)
					layout = {
						hidden = { "preview" },
						layout = {
							backdrop = false,
							width = 0.5,
							min_width = 80,
							max_width = 120,
							height = 0.4,
							min_height = 10,
							box = "vertical",
							border = true,
							title = "{title} {live} {flags}",
							title_pos = "center",
							{ win = "input", height = 1, border = "bottom" },
							{ win = "list", border = "none" },
							{ win = "preview", title = "{preview}", height = 0.5, border = "top" },
						},
					},
					sources = {
						files = { hidden = true },
						grep = { hidden = true },
					},
				},
			})
		end,
	},
}
