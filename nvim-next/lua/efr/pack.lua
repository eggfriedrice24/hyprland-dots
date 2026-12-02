-- vim.pack installs plugins and keeps nvim-pack-lock.json; this module only decides when each one
-- loads. Eager plugins are on the runtimepath from the start, lazy ones are installed but stay off
-- it until ensure() runs: from a key, a command or an event the plugin's file sets up.
local M = {}

---@class efr.Plugin
---@field src string
---@field name? string defaults to the repository name
---@field version? string|vim.VersionRange
---@field lazy? boolean
---@field deps? string[] names that must load first
---@field setup? fun() runs once, right after the plugin loads

local plugins = {} ---@type table<string, efr.Plugin>
local paths = {} ---@type table<string, string>
local loaded = {} ---@type table<string, boolean>

function M.gh(repo)
	return "https://github.com/" .. repo
end

local function warn(msg)
	vim.schedule(function()
		vim.notify(msg, vim.log.levels.WARN)
	end)
end

--- Load a registered plugin (dependencies first) and run its setup. Returns false when it is not
--- installed, so callers skip their action instead of erroring.
---@param name string
---@return boolean
function M.ensure(name)
	if loaded[name] then
		return true
	end
	local spec, path = plugins[name], paths[name]
	if not spec or not path then
		warn(("plugin %s is not installed"):format(name))
		return false
	end
	loaded[name] = true
	for _, dep in ipairs(spec.deps or {}) do
		M.ensure(dep)
	end
	vim.cmd.packadd(name)
	-- :packadd sources plugin/ but not after/plugin/
	for _, file in ipairs(vim.fn.glob(path .. "/after/plugin/**/*.{vim,lua}", false, true)) do
		vim.cmd.source(file)
	end
	if spec.setup then
		spec.setup()
	end
	return true
end

--- Map a key that loads the plugin first, then runs the action (keys are never replayed).
---@param mode string|string[]
---@param lhs string
---@param name string
---@param action fun()
---@param opts? vim.keymap.set.Opts
function M.key(mode, lhs, name, action, opts)
	vim.keymap.set(mode, lhs, function()
		if M.ensure(name) then
			return action()
		end
	end, opts)
end

--- Register and install every plugin in one vim.pack.add call, then set up the eager ones.
---@param specs efr.Plugin[]
function M.add(specs)
	local pack_specs = {}
	for _, spec in ipairs(specs) do
		spec.name = spec.name or spec.src:match("([^/]+)$"):gsub("%.git$", "")
		plugins[spec.name] = spec
		pack_specs[#pack_specs + 1] = { src = spec.src, name = spec.name, version = spec.version }
	end

	-- a failed clone makes vim.pack.add raise; the rest of the config must still load
	local ok, err = pcall(vim.pack.add, pack_specs, {
		load = function(plugin)
			local name = plugin.spec.name
			paths[name] = plugin.path
			if not plugins[name].lazy then
				-- bang: plugin/ files are sourced by the normal startup sequence, after init.lua
				vim.cmd.packadd({ name, bang = true })
				loaded[name] = true
			end
		end,
	})
	if not ok then
		warn("vim.pack: " .. tostring(err))
	end

	for _, spec in ipairs(specs) do
		if not spec.lazy and paths[spec.name] and spec.setup then
			spec.setup()
		end
	end
end

return M
