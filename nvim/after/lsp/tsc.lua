-- TypeScript 7's native server (lspconfig's "tsc"), the project's own binary (see efr/lsp/typescript.lua)
local ts = require("efr.lsp.typescript")

---@type vim.lsp.Config
return {
	cmd = function(dispatchers, config)
		return vim.lsp.rpc.start(ts.cmd(config.root_dir), dispatchers)
	end,
	root_dir = function(bufnr, on_dir)
		local pick = ts.resolve(bufnr)
		if pick and pick.server == "tsc" then
			on_dir(pick.root)
		end
	end,
}
