-- Which TypeScript server a buffer gets. TypeScript 7 (the Go rewrite) ships no tsserver.js, so
-- vtsls cannot run it: those projects get their own `tsc --lsp` (or `tsgo` from
-- @typescript/native-preview). Everything older gets vtsls. after/lsp/tsc.lua and
-- after/lsp/vtsls.lua both ask resolve(), so exactly one of them attaches.
local node = require("efr.lsp.node")

local M = {}

local lockfiles = { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock" }
local cmds = {} ---@type table<string, string[]> root -> native server command
local warned = {} ---@type table<string, boolean>

local function read_json(path)
	local file = io.open(path, "r")
	if not file then
		return
	end
	local ok, data = pcall(vim.json.decode, file:read("*a"))
	file:close()
	return ok and data or nil
end

local function major(version)
	return tonumber(tostring(version or ""):match("^[%^~>=v%s]*(%d+)"))
end

---@class efr.TsServer
---@field server "tsc"|"vtsls"
---@field root string

---@param bufnr integer
---@return efr.TsServer?
function M.resolve(bufnr)
	local file = vim.api.nvim_buf_get_name(bufnr)
	if file == "" then
		return
	end
	local root = vim.fs.root(bufnr, { lockfiles, { ".git" } }) or vim.fs.dirname(file)
	local declared ---@type integer?

	-- nearest install wins, from the file's directory up to the project root
	for dir in node.upward(vim.fs.dirname(file)) do
		local tsgo = dir .. "/node_modules/.bin/tsgo"
		if vim.fn.executable(tsgo) == 1 then
			cmds[root] = cmds[root] or { tsgo, "--lsp", "--stdio" }
			return { server = "tsc", root = root }
		end
		local pkg = read_json(dir .. "/node_modules/typescript/package.json")
		if pkg then
			if (major(pkg.version) or 0) >= 7 then
				cmds[root] = cmds[root] or { dir .. "/node_modules/typescript/bin/tsc", "--lsp", "--stdio" }
				return { server = "tsc", root = root }
			end
			return { server = "vtsls", root = root }
		end
		if not declared then
			local manifest = read_json(dir .. "/package.json")
			if manifest then
				local deps = vim.tbl_extend("force", manifest.dependencies or {}, manifest.devDependencies or {})
				declared = major(deps.typescript)
			end
		end
		if dir == root then
			break
		end
	end

	-- nothing installed yet (a fresh clone or worktree): vtsls carries its own TypeScript, which
	-- would read TypeScript 7 code with the old compiler, so those projects wait for the install
	if declared and declared >= 7 then
		if not warned[root] then
			warned[root] = true
			vim.schedule(function()
				vim.notify(
					("TypeScript %d is not installed in %s yet: no TS server until it is"):format(declared, root)
				)
			end)
		end
		return
	end
	return { server = "vtsls", root = root }
end

--- The native server command for a root resolve() picked tsc for.
---@param root string
---@return string[]
function M.cmd(root)
	return cmds[root] or { "tsgo", "--lsp", "--stdio" }
end

return M
