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
---@field build? fun() runs after vim.pack updates the plugin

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

--- Stand-in user commands: the first use loads the plugin, which defines the real command, then
--- runs it with the same range, bang and arguments.
---@param commands string[]
---@param name string
function M.cmd(commands, name)
	for _, command in ipairs(commands) do
		vim.api.nvim_create_user_command(command, function(args)
			pcall(vim.api.nvim_del_user_command, command)
			if M.ensure(name) then
				local range = args.range > 0 and ("%d,%d"):format(args.line1, args.line2) or ""
				vim.cmd(range .. command .. (args.bang and "!" or "") .. " " .. args.args)
			end
		end, { nargs = "*", bang = true, range = true })
	end
end

--- Load the plugin on the first of these events, then run the handlers the plugin just registered
--- for that event (and only those), so it sees the moment that loaded it. Handlers are called one
--- by one: many plugins (blink.cmp among them) register theirs without a group. Handlers that
--- report no id (some Vimscript ones) cannot be told apart and are not replayed.
--- With `cond`, only an event it accepts loads the plugin.
---@param events string[]
---@param name string
---@param cond? fun(ev: vim.api.keyset.create_autocmd.callback_args): boolean
function M.on(events, name, cond)
	local group = vim.api.nvim_create_augroup("efr.pack." .. name, { clear = true })
	vim.api.nvim_create_autocmd(events, {
		group = group,
		nested = true,
		callback = function(ev)
			if cond and not cond(ev) then
				return
			end
			pcall(vim.api.nvim_del_augroup_by_id, group)
			local before = {}
			for _, au in ipairs(vim.api.nvim_get_autocmds({ event = ev.event })) do
				if au.id then
					before[au.id] = true
				end
			end
			if not M.ensure(name) then
				return
			end
			for _, au in ipairs(vim.api.nvim_get_autocmds({ event = ev.event })) do
				local applies = au.buflocal and au.buffer == ev.buf
					or not au.buflocal and (au.pattern == "*" or au.pattern == ev.match)
				if au.id and not before[au.id] and applies then
					if au.callback then
						au.callback({
							id = au.id,
							event = ev.event,
							group = au.group,
							match = ev.match,
							buf = ev.buf,
							file = ev.file,
							data = ev.data,
						})
					elseif au.command and au.command ~= "" then
						vim.cmd(au.command)
					end
				end
			end
		end,
	})
end

--- Load the plugin the first time a buffer of one of these filetypes opens.
---@param filetypes string[]
---@param name string
function M.ft(filetypes, name)
	vim.api.nvim_create_autocmd("FileType", {
		group = vim.api.nvim_create_augroup("efr.pack." .. name, { clear = true }),
		pattern = filetypes,
		once = true,
		callback = function()
			M.ensure(name)
		end,
	})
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

	-- build steps run after vim.pack updates a plugin (it fires PackChanged), before the add below
	vim.api.nvim_create_autocmd("PackChanged", {
		group = vim.api.nvim_create_augroup("efr.pack", { clear = true }),
		callback = function(ev)
			local spec = plugins[ev.data.spec.name]
			if spec and spec.build and ev.data.kind == "update" then
				M.ensure(spec.name)
				spec.build()
			end
		end,
	})

	-- a failed clone makes vim.pack.add raise; the rest of the config must still load
	local ok, err = pcall(vim.pack.add, pack_specs, {
		-- the list is tracked config: installing what it names needs no question (and a headless
		-- install in stage 9 could not answer one)
		confirm = false,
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
