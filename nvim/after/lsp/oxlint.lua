-- The project's own oxlint first, so the editor reports what the project's lint script and CI do
-- (rules, defaults and config keys change between oxlint releases). Monorepos hoist the binary
-- above the config, so the search goes upward (lspconfig only looks in the root). A Vite+ project
-- lints through `vp lint`. A project oxlint too old to serve (no --lsp) falls back to Mason's.
local node = require("efr.lsp.node")

local serves = {} ---@type table<string, boolean> binary -> its --help lists --lsp
local warned = {} ---@type table<string, boolean>

---@param bin string
---@return boolean
local function has_lsp(bin)
	if serves[bin] == nil then
		local done = vim.system({ bin, "--help" }, { text = true }):wait(3000)
		serves[bin] = done.code == 0 and (done.stdout or ""):find("%-%-lsp") ~= nil
	end
	return serves[bin]
end

---@param root? string
---@return string[]
local function command(root)
	for dir in root and node.upward(root) or function() end do
		local bin = dir .. "/node_modules/.bin/"
		if vim.fn.executable(bin .. "oxlint") == 1 then
			if has_lsp(bin .. "oxlint") then
				return { bin .. "oxlint", "--lsp" }
			end
			if not warned[bin] then
				warned[bin] = true
				vim.schedule(function()
					vim.notify(("oxlint in %s has no language server (--lsp): using Mason's"):format(dir))
				end)
			end
			break
		end
		if vim.fn.executable(bin .. "vp") == 1 then
			return { bin .. "vp", "lint", "--lsp" }
		end
	end
	if vim.fn.executable("oxlint") == 0 and vim.fn.executable("vp") == 1 then
		return { "vp", "lint", "--lsp" }
	end
	return { "oxlint", "--lsp" }
end

---@type vim.lsp.Config
return {
	cmd = function(dispatchers, config)
		return vim.lsp.rpc.start(command(config.root_dir), dispatchers)
	end,
}
