-- The file's name at the top right of each window, as incline did, but only while a tab shows two or
-- more files: alone, the statusline already names it and the row is worth more as code.
local M = {}

local ours = "%!v:lua.require'efr.util.winbar'.render()"

local function is_file_win(win)
	local buf = vim.api.nvim_win_get_buf(win)
	return vim.api.nvim_win_get_config(win).relative == ""
		and vim.bo[buf].buftype == ""
		and vim.api.nvim_buf_get_name(buf) ~= ""
end

--- Show or hide the bars of the current tab's windows. A winbar another plugin set is left alone.
function M.update()
	local wins = vim.tbl_filter(is_file_win, vim.api.nvim_tabpage_list_wins(0))
	local show = {}
	if #wins > 1 then
		require("efr.pack").ensure("mini.icons")
		for _, win in ipairs(wins) do
			show[win] = true
		end
	end
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local current = vim.wo[win].winbar
		if show[win] and current == "" then
			vim.wo[win].winbar = ours
		elseif not show[win] and current == ours then
			vim.wo[win].winbar = ""
		end
	end
end

function M.render()
	local win = vim.g.statusline_winid
	local buf = vim.api.nvim_win_get_buf(win)
	local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
	local icon = ""
	if package.loaded["mini.icons"] then
		icon = MiniIcons.get("file", name) .. " "
	end
	local modified = vim.bo[buf].modified and " ●" or ""
	local hl = win == vim.api.nvim_get_current_win() and "%#EfrWinbar#" or "%#EfrWinbarNC#"
	return "%=" .. hl .. " " .. icon .. name:gsub("%%", "%%%%") .. modified .. " "
end

return M
