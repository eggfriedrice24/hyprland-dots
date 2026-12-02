-- schemas for the files edited most, written here instead of the SchemaStore plugin
---@type vim.lsp.Config
return {
	settings = {
		json = {
			validate = { enable = true },
			schemas = {
				{ fileMatch = { "package.json" }, url = "https://json.schemastore.org/package.json" },
				{ fileMatch = { "tsconfig*.json" }, url = "https://json.schemastore.org/tsconfig.json" },
				{ fileMatch = { "jsconfig*.json" }, url = "https://json.schemastore.org/jsconfig.json" },
			},
		},
	},
}
