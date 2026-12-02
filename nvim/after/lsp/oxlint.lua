-- oxlint where the project configures it; monorepos hoist the binary above the config, so search
-- upward (lspconfig only looks next to the config), then Mason's copy
local node = require("efr.lsp.node")

---@type vim.lsp.Config
return {
	cmd = function(dispatchers, config)
		local bin = config.root_dir and node.bin(config.root_dir, "oxlint") or "oxlint"
		return vim.lsp.rpc.start({ bin, "--lsp" }, dispatchers)
	end,
}
