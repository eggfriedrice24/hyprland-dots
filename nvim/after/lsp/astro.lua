-- astro-ls needs a TypeScript SDK with typescript.js. lspconfig takes the project's, which a
-- project without typescript lacks, and TypeScript 7 no longer ships; fall back to the copy
-- Mason installs with the server.
local base = dofile(vim.api.nvim_get_runtime_file("lsp/astro.lua", false)[1])

---@type vim.lsp.Config
return {
	before_init = function(params, config)
		base.before_init(params, config)
		local ts = config.init_options.typescript
		if ts.tsdk and vim.uv.fs_stat(ts.tsdk .. "/typescript.js") then
			return
		end
		local mason = vim.env.MASON or (vim.fn.stdpath("data") .. "/mason")
		ts.tsdk = mason .. "/packages/astro-language-server/node_modules/typescript/lib"
	end,
}
