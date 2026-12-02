-- A label at the top of each window, only while a tab shows two or more files: alone, the
-- statusline already names it and the row is worth more as code. The active split gets a yolk ▎
-- before its path, like lazygit's focused border; the others show only the name, in comment. No
-- background, so the code under it stays glass.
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
	local path = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:.")
	local dir, name = path:match("^(.*/)([^/]+)$")
	if not name then
		dir, name = "", path
	end
	local modified = vim.bo[buf].modified and "%#EfrWinModified# ●" or ""
	if win ~= vim.api.nvim_get_current_win() then
		return "%#EfrWinNC# " .. name:gsub("%%", "%%%%") .. modified
	end
	return "%#EfrWinMark#▎%#EfrWinDir#"
		.. dir:gsub("%%", "%%%%")
		.. "%#EfrWinName#"
		.. name:gsub("%%", "%%%%")
		.. modified
end

return M
