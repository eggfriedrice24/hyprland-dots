-- Tabs, shown only when there are two or more, drawn like ghostty's tab strip: the current tab
-- raised with a yolk underline and its number in the yolk, the others comment-grey.
local M = {}

local function label(tab)
	local modified = false
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
		local buf = vim.api.nvim_win_get_buf(win)
		if vim.bo[buf].filetype:find("^codediff") then
			return "CodeDiff", false
		end
		modified = modified or vim.bo[buf].modified
	end
	local buf = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))
	local name = vim.api.nvim_buf_get_name(buf):gsub("^oil://", ""):gsub("/$", "")
	name = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":t")
	return name, modified
end

function M.render()
	local current = vim.api.nvim_get_current_tabpage()
	local s = {}
	for i, tab in ipairs(vim.api.nvim_list_tabpages()) do
		local sel = tab == current and "Sel" or ""
		local name, modified = label(tab)
		s[#s + 1] = ("%%%dT%%#EfrTabNum%s# %d %%#EfrTab%s#%s%s%%#EfrTab%s# "):format(
			i,
			sel,
			i,
			sel,
			name:gsub("%%", "%%%%"),
			modified and ("%#EfrTabModified" .. sel .. "# ●") or "",
			sel
		)
	end
	return table.concat(s) .. "%#EfrTabFill#%T"
end

return M
