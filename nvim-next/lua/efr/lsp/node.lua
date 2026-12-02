-- Finding a project's own Node tools: monorepos hoist them to the repository root, so a config in
-- apps/mobile may have its binary several directories up.
local M = {}

--- Directories from `dir` up to the filesystem root, `dir` first.
---@param dir string
---@return fun(): string?
function M.upward(dir)
	local list = { dir }
	for parent in vim.fs.parents(dir) do
		list[#list + 1] = parent
	end
	local i = 0
	return function()
		i = i + 1
		return list[i]
	end
end

--- The nearest node_modules/.bin/<name> at or above `dir`.
---@param dir string
---@param name string
---@return string?
function M.bin(dir, name)
	for d in M.upward(dir) do
		local path = d .. "/node_modules/.bin/" .. name
		if vim.fn.executable(path) == 1 then
			return path
		end
	end
end

return M
