-- Every key this config maps with a description, and the file that maps it, for the cheatsheet
-- (efr/util/cheatsheet.lua). track() runs first in init.lua and wraps vim.keymap.set: each call from
-- a file under lua/efr/ is noted once (mode and keys), so the cheatsheet lists what the config
-- defines, never Neovim's defaults or a plugin's own keys, and a key added anywhere shows up there
-- without a second list to keep. pack.key calls are noted under the file that calls pack.key.
local M = {}

---@class efr.Key
---@field modes string[]
---@field lhs string
---@field desc string
---@field file string config file under lua/efr/, without .lua (config/keymaps, plugins/git)

---@type efr.Key[]
M.list = {}
local seen = {}

---@param modes string|string[]
---@param lhs string
---@param desc string
---@param file string
function M.note(modes, lhs, desc, file)
	modes = type(modes) == "table" and modes or { modes }
	local id = table.concat(modes, " ") .. "\0" .. lhs
	if seen[id] then
		return
	end
	seen[id] = true
	M.list[#M.list + 1] = { modes = modes, lhs = lhs, desc = desc, file = file }
end

function M.track()
	local set = vim.keymap.set
	---@diagnostic disable-next-line: duplicate-set-field
	vim.keymap.set = function(modes, lhs, rhs, opts)
		if opts and opts.desc then
			-- the nearest caller under lua/efr/ that is not the loader
			for level = 2, 6 do
				local info = debug.getinfo(level, "S")
				if not info then
					break
				end
				local file = info.source:match("/lua/efr/(.+)%.lua$")
				if file and file ~= "pack" then
					M.note(modes, lhs, opts.desc, file)
					break
				end
			end
		end
		return set(modes, lhs, rhs, opts)
	end
end

return M
