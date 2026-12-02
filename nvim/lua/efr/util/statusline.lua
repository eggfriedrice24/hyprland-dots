-- The global statusline: one bg_dark strip, the mode as its one filled chip.
--   N   main +3 ~1 -2  src/api/user.ts ●        ● 1 ▲ 2  ts_ls · eslint  typescript  7:46 58%
-- Left: mode, branch and changes, the path (directory dim, name bold), unsaved. Right: pending
-- keys, a macro being recorded, the review base, diagnostics, servers, filetype, then line:col on
-- a raised block. Groups with nothing to say fold away; a narrow screen drops the servers, the
-- filetype and the directory first. Colours are the Efr* groups from efr/config/look.lua.
local M = {}

local modes = {
	n = { "N", "EfrSlNormal" },
	i = { "I", "EfrSlInsert" },
	v = { "V", "EfrSlVisual" },
	V = { "V", "EfrSlVisual" },
	["\22"] = { "V", "EfrSlVisual" },
	s = { "S", "EfrSlVisual" },
	S = { "S", "EfrSlVisual" },
	["\19"] = { "S", "EfrSlVisual" },
	R = { "R", "EfrSlReplace" },
	c = { "C", "EfrSlCommand" },
	t = { "T", "EfrSlTerminal" },
}

-- below this many columns the right side keeps only what changes while you work
local narrow = 100

-- server names per buffer, kept by LspAttach/LspDetach so drawing never loads vim.lsp
local servers = {}

function M.track_lsp(buf)
	local names = {}
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
		names[#names + 1] = client.name
	end
	servers[buf] = #names > 0 and table.concat(names, " · ") or nil
end

local function esc(s)
	return (s:gsub("%%", "%%%%"))
end

local function git()
	local head = vim.b.gitsigns_head
	if not head or head == "" then
		return ""
	end
	-- nerd-font icons as escapes: private-use characters get lost in copy and paste
	local s = { "%#EfrSlBranchIcon# \u{e725} %#EfrSl#" .. esc(head) }
	local d = vim.b.gitsigns_status_dict
	if d then
		if (d.added or 0) > 0 then
			s[#s + 1] = "%#EfrSlAdd# +" .. d.added
		end
		if (d.changed or 0) > 0 then
			s[#s + 1] = "%#EfrSlChange# ~" .. d.changed
		end
		if (d.removed or 0) > 0 then
			s[#s + 1] = "%#EfrSlDelete# -" .. d.removed
		end
	end
	return table.concat(s)
end

local function file(wide)
	local buf = vim.api.nvim_get_current_buf()
	local name
	if vim.bo[buf].buftype == "terminal" then
		name = vim.b[buf].term_title or "terminal"
	else
		name = vim.api.nvim_buf_get_name(buf):gsub("^oil://", "")
		name = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:.")
	end
	local dir, tail = name:match("^(.*/)([^/]+/?)$")
	if not tail then
		dir, tail = "", name
	end
	local s = "  " .. (wide and "%#EfrSlDir#" .. esc(dir) or "") .. "%#EfrSlFile#" .. esc(tail)
	if vim.bo[buf].modified then
		s = s .. "%#EfrSlModified# ●"
	elseif vim.bo[buf].readonly or not vim.bo[buf].modifiable then
		s = s .. "%#EfrSlDim# \u{f033e}"
	end
	return s
end

-- the same glyphs as the gutter signs (efr/config/diagnostics.lua)
local severity = {
	{ "EfrSlError", "●" },
	{ "EfrSlWarn", "▲" },
	{ "EfrSlInfo", "■" },
	{ "EfrSlHint", "◆" },
}

local function diagnostics()
	local counts = vim.diagnostic.count(0)
	local s = {}
	for level, item in ipairs(severity) do
		if (counts[level] or 0) > 0 then
			s[#s + 1] = ("%%#%s#%s %d"):format(item[1], item[2], counts[level])
		end
	end
	return table.concat(s, "%#EfrSl# ")
end

local function right(wide)
	local groups = {}
	local reg = vim.fn.reg_recording()
	if reg ~= "" then
		groups[#groups + 1] = "%#EfrSlRec#● rec @" .. reg
	end
	if vim.g.efr_git_base then
		groups[#groups + 1] = "%#EfrSlBase#vs " .. esc(vim.g.efr_git_base)
	end
	groups[#groups + 1] = diagnostics()
	if wide then
		local lsp = servers[vim.api.nvim_get_current_buf()]
		if lsp then
			groups[#groups + 1] = "%#EfrSlDim#" .. lsp
		end
		local enc, ff = vim.bo.fileencoding, vim.bo.fileformat
		if enc ~= "" and enc ~= "utf-8" then
			groups[#groups + 1] = "%#EfrSlDim#" .. enc
		end
		if ff ~= "unix" then
			groups[#groups + 1] = "%#EfrSlDim#" .. ff
		end
		if vim.bo.filetype ~= "" then
			groups[#groups + 1] = "%#EfrSlDim#" .. vim.bo.filetype
		end
	end
	local s = {}
	for _, g in ipairs(groups) do
		if g ~= "" then
			s[#s + 1] = g
		end
	end
	-- pending keys (d2, "a) first: %S is empty when there are none
	local joined = table.concat(s, "%#EfrSl#  ")
	return "%#EfrSlDim#%S%#EfrSl# " .. joined .. (joined ~= "" and "  " or "") .. "%#EfrSlPos# %l:%c %#EfrSlPct#%P "
end

function M.render()
	local mode = modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or modes.n
	local wide = vim.o.columns >= narrow
	return table.concat({
		("%%#%s# %s %%#EfrSl#"):format(mode[2], mode[1]),
		git(),
		file(wide),
		"%#EfrSl#%=",
		right(wide),
	})
end

return M
