-- TypeScript before 7: vtsls, VS Code's TypeScript extension as a server (see efr/lsp/typescript.lua)
local ts = require("efr.lsp.typescript")

---@type vim.lsp.Config
return {
	root_dir = function(bufnr, on_dir)
		local pick = ts.resolve(bufnr)
		if pick and pick.server == "vtsls" then
			on_dir(pick.root)
		end
	end,
	settings = {
		vtsls = {
			autoUseWorkspaceTsdk = true,
			enableMoveToFileCodeAction = true,
			experimental = { completion = { enableServerSideFuzzyMatch = true } },
		},
		typescript = { updateImportsOnFileMove = { enabled = "always" } },
		javascript = { updateImportsOnFileMove = { enabled = "always" } },
	},
}
