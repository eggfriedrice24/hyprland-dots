-- The global statusline: mode | branch and changes | diagnostics | file ... pending keys, macro,
-- review base, servers, filetype, position. Colours are the Efr* groups from efr/config/look.lua.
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
	t = { "T", "EfrSlCommand" },
}

-- server names per buffer, kept by LspAttach/LspDetach so drawing never loads vim.lsp
local servers = {}

function M.track_lsp(buf)
	local names = {}
	for _, client in ipairs(vim.lsp.get_clients({ bufnr = buf })) do
		names[#names + 1] = client.name
	end
	servers[buf] = #names > 0 and table.concat(names, " ") or nil
end

local function git()
	local head = vim.b.gitsigns_head
	if not head or head == "" then
		return ""
	end
	local s = { "%#EfrSlB# \u{e725} " .. head .. " " }
	local d = vim.b.gitsigns_status_dict
	if d then
		if (d.added or 0) > 0 then
			s[#s + 1] = "%#EfrSlAdd#+" .. d.added .. " "
		end
		if (d.changed or 0) > 0 then
			s[#s + 1] = "%#EfrSlChange#~" .. d.changed .. " "
		end
		if (d.removed or 0) > 0 then
			s[#s + 1] = "%#EfrSlDelete#-" .. d.removed .. " "
		end
	end
	return table.concat(s)
end

-- nerd-font icons as escapes: private-use characters get lost in copy and paste
local severity = {
	{ "EfrSlError", "\u{f057} " },
	{ "EfrSlWarn", "\u{f071} " },
	{ "EfrSlInfo", "\u{f05a} " },
	{ "EfrSlHint", "\u{f0335} " },
}

local function diagnostics()
	local counts = vim.diagnostic.count(0)
	local s = {}
	for level, item in ipairs(severity) do
		if (counts[level] or 0) > 0 then
			s[#s + 1] = ("%%#%s#%s%d"):format(item[1], item[2], counts[level])
		end
	end
	return #s > 0 and " " .. table.concat(s, " ") or ""
end

local function file()
	local name = vim.api.nvim_buf_get_name(0):gsub("^oil://", "")
	name = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":~:.")
	local mark = vim.bo.modified and "%#EfrSlModified# ●"
		or (vim.bo.readonly or not vim.bo.modifiable) and " 󰌾"
		or ""
	return "%#EfrSl# " .. name:gsub("%%", "%%%%") .. mark
end

local function right(mode_hl)
	local s = { "%#EfrSlAccent#%S " }
	local reg = vim.fn.reg_recording()
	if reg ~= "" then
		s[#s + 1] = "recording @" .. reg .. "  "
	end
	if vim.g.efr_git_base then
		s[#s + 1] = "vs " .. vim.g.efr_git_base .. "  "
	end
	local lsp = servers[vim.api.nvim_get_current_buf()]
	if lsp then
		s[#s + 1] = "%#EfrSlLsp#󰒋 " .. lsp .. "  "
	end
	s[#s + 1] = "%#EfrSl#"
	if vim.bo.fileencoding ~= "" and vim.bo.fileencoding ~= "utf-8" then
		s[#s + 1] = vim.bo.fileencoding .. "  "
	end
	if vim.bo.fileformat ~= "unix" then
		s[#s + 1] = vim.bo.fileformat .. "  "
	end
	if vim.bo.filetype ~= "" then
		s[#s + 1] = vim.bo.filetype .. "  "
	end
	s[#s + 1] = "%#EfrSlB# %P %#" .. mode_hl .. "# %l:%c "
	return table.concat(s)
end

function M.render()
	local mode = modes[vim.api.nvim_get_mode().mode:sub(1, 1)] or modes.n
	return table.concat({
		("%%#%s# %s "):format(mode[2], mode[1]),
		git(),
		"%#EfrSl#",
		diagnostics(),
		file(),
		"%=",
		right(mode[2]),
	})
end

return M
