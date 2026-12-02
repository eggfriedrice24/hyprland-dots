local pack = require("efr.pack")

-- the first insert or : line loads blink; LSP servers already advertise its capabilities
-- (efr/plugins/lsp.lua), so starting late costs nothing
pack.on({ "InsertEnter", "CmdlineEnter" }, "blink.cmp")

-- emmet offers an abbreviation for nearly every word typed in TSX; keep it under real symbols
local function lower_emmet(_, items)
	for _, item in ipairs(items) do
		if item.client_name == "emmet_language_server" then
			item.score_offset = (item.score_offset or 0) - 6
		end
	end
	return items
end

return {
	{
		src = pack.gh("saghen/blink.cmp"),
		-- release tags only: blink downloads its prebuilt fuzzy matcher for the tag
		version = vim.version.range("1.*"),
		lazy = true,
		setup = function()
			require("blink.cmp").setup({
				keymap = {
					preset = "default",
					["<CR>"] = { "accept", "fallback" },
					["<Tab>"] = { "select_next", "fallback" },
					["<S-Tab>"] = { "select_prev", "fallback" },
					["<C-k>"] = { "select_prev", "fallback" },
					["<C-j>"] = { "select_next", "fallback" },
					["<C-b>"] = { "scroll_documentation_up", "fallback" },
					["<C-f>"] = { "scroll_documentation_down", "fallback" },
					["<C-space>"] = { "show", "show_documentation", "hide_documentation" },
					["<C-e>"] = { "hide" },
				},
				completion = {
					accept = { auto_brackets = { enabled = true } },
					documentation = { auto_show = true, auto_show_delay_ms = 200 },
				},
				signature = { enabled = true },
				sources = {
					default = { "lsp", "path", "snippets", "buffer" },
					providers = {
						lsp = { transform_items = lower_emmet },
					},
				},
			})
		end,
	},
}
