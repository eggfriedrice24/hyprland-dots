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

-- a terminal in a bottom split, a third of the height (normal mode only: a space then t is typed in
-- shells all the time); <C-;> leaves terminal mode
pack.key("n", "<leader>t", "snacks.nvim", function()
	Snacks.terminal.toggle(nil, { win = { position = "bottom", height = 0.3 } })
end, { desc = "Toggle the terminal" })

-- vim.ui.select (code actions, :Pick-style prompts) through the picker, without loading it early
---@diagnostic disable-next-line: duplicate-set-field
vim.ui.select = function(...)
	pack.ensure("snacks.nvim")
	return Snacks.picker.select(...)
end

-- a bare `nvim` opens the dashboard (efr/util/dashboard.lua): snacks loads once the UI is there
-- and opens it at once; any other start leaves snacks to its first key, and the dashboard then
-- sees the arguments and stays shut
pack.on({ "UIEnter" }, "snacks.nvim", function()
	return vim.fn.argc(-1) == 0
end)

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
				dashboard = require("efr.util.dashboard").opts(),
				picker = {
					enabled = true,
					prompt = "❯ ",
					-- Two shapes, one style: glass floats (no backdrop) with rounded hairline
					-- borders and the title as the one yolk chip (the theme's Snacks* groups).
					-- Choosing a name gets a narrow card; reading content a wide pair with the
					-- preview beside the list.
					layouts = {
						-- the search line over the results; <a-p> shows a preview under them
						card = {
							hidden = { "preview" },
							layout = {
								backdrop = false,
								width = 76,
								min_width = 60,
								height = 16,
								min_height = 10,
								box = "vertical",
								border = "rounded",
								title = " {title} {live} {flags}",
								{ win = "input", height = 1, border = "bottom" },
								{ win = "list", border = "none" },
								{ win = "preview", title = "{preview}", height = 0.5, border = "top" },
							},
						},
						wide = {
							layout = {
								backdrop = false,
								width = 0.94,
								height = 0.86,
								box = "horizontal",
								{
									box = "vertical",
									border = "rounded",
									title = " {title} {live} {flags}",
									{ win = "input", height = 1, border = "bottom" },
									{ win = "list", border = "none" },
								},
								{ win = "preview", title = "{preview}", border = "rounded", width = 0.53 },
							},
						},
					},
					layout = "card",
					-- one Esc closes it from the search line too (snacks' default leaves insert
					-- mode first); <c-j>/<c-k> move through the results without leaving it
					win = { input = { keys = { ["<Esc>"] = { "close", mode = { "n", "i" } } } } },
					sources = {
						files = { hidden = true },
						grep = { hidden = true, layout = "wide" },
						grep_word = { layout = "wide" },
						git_diff = { layout = "wide" },
						diagnostics = { layout = "wide" },
						lines = { layout = "wide" },
					},
				},
			})
		end,
	},
}
