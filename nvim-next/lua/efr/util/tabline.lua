-- Tabs, shown only when there are two or more: number and the file each one is on.
local M = {}

local function label(tab)
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
		if vim.bo[vim.api.nvim_win_get_buf(win)].filetype:find("^codediff") then
			return "CodeDiff"
		end
	end
	local buf = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))
	local name = vim.api.nvim_buf_get_name(buf):gsub("^oil://", ""):gsub("/$", "")
	name = name == "" and "[No Name]" or vim.fn.fnamemodify(name, ":t")
	return name .. (vim.bo[buf].modified and " ●" or "")
end

function M.render()
	local current = vim.api.nvim_get_current_tabpage()
	local s = {}
	for i, tab in ipairs(vim.api.nvim_list_tabpages()) do
		local hl = tab == current and "%#EfrTabSel#" or "%#EfrTab#"
		local name = label(tab):gsub("%%", "%%%%")
		s[#s + 1] = ("%s%%%dT %d %s "):format(hl, i, i, name)
	end
	return table.concat(s) .. "%#EfrTabFill#%T"
end

return M
