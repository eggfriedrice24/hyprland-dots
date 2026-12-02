-- One glyph per severity, the same in the gutter, the virtual text and the statusline
-- (efr/util/statusline.lua): plain geometric shapes, so they need no nerd font.
local glyph = {
	[vim.diagnostic.severity.ERROR] = "●",
	[vim.diagnostic.severity.WARN] = "▲",
	[vim.diagnostic.severity.INFO] = "■",
	[vim.diagnostic.severity.HINT] = "◆",
}

vim.diagnostic.config({
	virtual_text = {
		source = "if_many",
		prefix = function(diagnostic)
			return glyph[diagnostic.severity]
		end,
		spacing = 2,
	},
	signs = { text = glyph },
	underline = true,
	update_in_insert = false,
	severity_sort = true,
	float = {
		source = true,
		header = "",
		prefix = "",
		max_width = 80,
		max_height = 20,
	},
})
