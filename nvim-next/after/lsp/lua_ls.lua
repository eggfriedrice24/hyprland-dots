---@type vim.lsp.Config
return {
	settings = {
		Lua = {
			workspace = { checkThirdParty = false },
			completion = { workspaceWord = true, callSnippet = "Both" },
			doc = { privateName = { "^_" } },
			type = { castNumberToInteger = true },
			diagnostics = {
				disable = { "incomplete-signature-doc", "trailing-space" },
				globals = { "vim" },
				groupSeverity = { strong = "Warning", strict = "Warning" },
				groupFileStatus = {
					ambiguity = "Opened",
					await = "Opened",
					codestyle = "None",
					duplicate = "Opened",
					global = "Opened",
					luadoc = "Opened",
					redefined = "Opened",
					strict = "Opened",
					strong = "Opened",
					["type-check"] = "Opened",
					unbalanced = "Opened",
					unused = "Opened",
				},
				unusedLocalExclude = { "_*" },
			},
			-- stylua formats Lua
			format = { enable = false },
		},
	},
}
