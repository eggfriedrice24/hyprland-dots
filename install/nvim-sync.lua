-- Stage 9, run headless after init.lua: `nvim --headless "+luafile install/nvim-sync.lua"`.
-- init.lua's vim.pack.add has installed every missing plugin at its commit in nvim-pack-lock.json.
-- Plugins installed earlier move to their locked commit here (a pulled lockfile). Exits 1 while a
-- plugin is missing or off its commit. The caller restores the lockfile if a failed clone
-- rewrote it.
local lockfile = vim.fn.stdpath("config") .. "/nvim-pack-lock.json"
local lock = vim.json.decode(table.concat(vim.fn.readfile(lockfile), "\n")).plugins

-- the commit each plugin has checked out (vim.pack.get() reports the lockfile's, not the checkout's)
local function off_lock()
	local revs = {}
	for _, plugin in ipairs(vim.pack.get()) do
		local head = vim.system({ "git", "-C", plugin.path, "rev-parse", "HEAD" }, { text = true }):wait()
		revs[plugin.spec.name] = head.code == 0 and vim.trim(head.stdout) or nil
	end
	local off = {}
	for name, entry in pairs(lock) do
		if revs[name] ~= entry.rev then
			off[#off + 1] = name
		end
	end
	table.sort(off)
	return off
end

if #off_lock() > 0 then
	vim.pack.update(nil, { target = "lockfile", force = true })
end
local off = off_lock()
if #off > 0 then
	io.stderr:write("not at the locked commit: " .. table.concat(off, ", ") .. "\n")
	vim.cmd.cquit()
end
vim.cmd.qall({ bang = true })
