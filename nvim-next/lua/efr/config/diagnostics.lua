vim.diagnostic.config({
	virtual_text = {
		source = "if_many",
		prefix = "●",
		spacing = 2,
	},
	signs = {
		text = {
			-- nerd-font icons as escapes: private-use characters get lost in copy and paste
			[vim.diagnostic.severity.ERROR] = "\u{f057}",
			[vim.diagnostic.severity.WARN] = "\u{f071}",
			[vim.diagnostic.severity.HINT] = "\u{f0335}",
			[vim.diagnostic.severity.INFO] = "\u{f05a}",
		},
	},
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
