local pack = require("efr.pack")

-- Files as a buffer: rename, create and delete by editing lines, then :w. No tree; a float that
-- comes and goes like the picker. netrw is off (efr/config/options.lua), so oil also takes over
-- `nvim .` and `:e <dir>`.

local function is_dir(path)
	return path ~= "" and vim.fn.isdirectory(path) == 1
end

-- `nvim <dir>`: the directory is already the current buffer when startup ends; oil's setup takes
-- it over then
vim.api.nvim_create_autocmd("VimEnter", {
	group = vim.api.nvim_create_augroup("efr.oil", { clear = true }),
	once = true,
	callback = function()
		if is_dir(vim.api.nvim_buf_get_name(0)) then
			pack.ensure("oil.nvim")
		end
	end,
})
-- `:e <dir>` later: load on the first directory buffer and let oil's handler take it
pack.on({ "BufAdd" }, "oil.nvim", function(ev)
	return vim.v.vim_did_enter == 1 and is_dir(ev.file)
end)

-- the current file's directory (nil: oil's cwd), and the project root. In an oil buffer (`nvim .`)
-- the directory it shows: given nil there, oil opens its parent, as its "up" does
local function here()
	if vim.bo.filetype == "oil" then
		return require("oil").get_current_dir()
	end
	local name = vim.api.nvim_buf_get_name(0)
	return name ~= "" and vim.bo.buftype == "" and vim.fs.dirname(name) or nil
end
local function root()
	return vim.fs.root(0, ".git") or vim.fn.getcwd()
end

local function float(dir)
	return function()
		require("oil").open_float(dir())
	end
end
pack.key("n", "sf", "oil.nvim", float(here), { desc = "Files beside this one" })
pack.key("n", "ex", "oil.nvim", float(root), { desc = "Files at the project root" })

-- ff and ft inside the float: the picker's search, under the directory the float shows
local function search_here(source)
	return function()
		local dir = require("oil").get_current_dir()
		require("oil").close()
		if dir and pack.ensure("snacks.nvim") then
			Snacks.picker[source]({ cwd = dir, hidden = true })
		end
	end
end
-- oil maps them itself, so the cheatsheet hears of them here
require("efr.util.keys").note("n", "ff", "In sf: find files under its directory", "plugins/oil", true)
require("efr.util.keys").note("n", "ft", "In sf: grep under its directory", "plugins/oil", true)

-- Servers that fix imports after a rename (vtsls answers didRenameFiles with an edit, where oil's
-- own autosave only covers willRenameFiles) leave the edited files unsaved. For a few seconds
-- after a move, save what such an edit changes, unless that buffer had unsaved edits already.
local function save_rename_edits()
	local until_ns = 0
	vim.api.nvim_create_autocmd("User", {
		pattern = "OilActionsPost",
		callback = function(ev)
			for _, action in ipairs(ev.data.actions or {}) do
				if action.type == "move" then
					until_ns = vim.uv.hrtime() + 5e9
					return
				end
			end
		end,
	})
	local apply = vim.lsp.handlers["workspace/applyEdit"]
	vim.lsp.handlers["workspace/applyEdit"] = function(err, params, ctx)
		if vim.uv.hrtime() > until_ns or not params then
			return apply(err, params, ctx)
		end
		local uris = vim.tbl_keys(params.edit.changes or {})
		for _, change in ipairs(params.edit.documentChanges or {}) do
			uris[#uris + 1] = change.textDocument and change.textDocument.uri
		end
		local clean = {}
		for _, uri in ipairs(uris) do
			local buf = vim.uri_to_bufnr(uri)
			if not (vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified) then
				clean[#clean + 1] = buf
			end
		end
		local result = apply(err, params, ctx)
		for _, buf in ipairs(clean) do
			if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified then
				vim.api.nvim_buf_call(buf, function()
					-- the edit as the server made it: no formatter runs on a file you did not touch
					vim.cmd("silent! noautocmd write")
				end)
			end
		end
		return result
	end
end

return {
	{
		src = pack.gh("stevearc/oil.nvim"),
		lazy = true,
		deps = { "mini.icons" },
		setup = function()
			require("oil").setup({
				columns = { "icon" },
				view_options = { show_hidden = true },
				-- a rename or a new file goes through without a prompt; deletes still ask
				skip_confirm_for_simple_edits = true,
				keymaps = {
					-- as in the old telescope file browser
					["h"] = { "actions.parent", mode = "n" },
					["l"] = { "actions.select", mode = "n" },
					["q"] = { "actions.close", mode = "n" },
					-- only the float: in a full window (`nvim .`) a reflex Esc would swap the buffer away
					["<Esc>"] = {
						function()
							if vim.w.is_oil_win then
								require("oil").close()
							end
						end,
						mode = "n",
						desc = "Close the float",
					},
					["N"] = {
						function()
							vim.api.nvim_feedkeys("o", "n", false)
						end,
						mode = "n",
						desc = "New file or directory (end with / for a directory), then :w",
					},
					["ff"] = { search_here("files"), mode = "n", desc = "Find files under this directory" },
					["ft"] = { search_here("grep"), mode = "n", desc = "Grep under this directory" },
				},
				float = {
					max_width = 0.5,
					max_height = 0.6,
					border = "rounded",
				},
				-- a rename or move asks the language servers to fix imports, and saves the files
				-- they changed that had no unsaved edits
				lsp_file_methods = { autosave_changes = "unmodified" },
			})
			save_rename_edits()
		end,
	},
}
